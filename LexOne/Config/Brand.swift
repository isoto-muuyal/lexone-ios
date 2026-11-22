//
//  Brand.swift
//  LexOne
//
//  LexOne brand terminology.
//
//  This file is the iOS analog of the Android lawyers-flavor
//  `app/src/lawyers/res/values/strings.xml` override. Because iOS has no
//  Localizable.strings in this codebase, every user-facing brand-dependent
//  phrase lives here. Call sites reference `Brand.xxx` instead of hardcoded
//  string literals; compilation conditions pick the right wording at build
//  time.
//
//  To swap vocabulary per target:
//    - LexOne  target: `SWIFT_ACTIVE_COMPILATION_CONDITIONS = LEXAYUDA`
//      in xcconfig / build settings → `#if LEXAYUDA` branch
//
//  Terminology mapping (TaskRabbit-style → Legal):
//    tasker          → attorney
//    task            → matter
//    book / booking  → consultation
//    hire            → retain
//    portfolio       → credentials
//    category        → practice area
//    need (noun)     → matter
//    job             → case
//    quote / price   → fee quote / fee
//

import Foundation

enum Brand {

    // MARK: - Brand identity

    #if LEXAYUDA
    static let appName      = "LexOne"
    static let appTenant    = "lawyers"
    static let adminTeam    = "LexOne team"
    #else
    static let appName      = "LexOne"
    static let appTenant    = "home_services"
    static let adminTeam    = "LexOne team"
    #endif

    // MARK: - Attorney (was: "tasker")

    #if LEXAYUDA
    static let tasker                    = "Attorney"
    static let taskers                   = "Attorneys"
    static let taskerLogin               = "Attorney login"
    static let becomeTasker              = "Join as an Attorney"
    static let loginAsTasker             = "Login as\nAttorney"
    static let signupAsTasker            = "Sign up as\nAttorney"
    static let reviewToTasker            = "Review attorney"
    static let rewardToTasker            = "Reward to attorney"
    static let tipsToTasker              = "Tips to attorney"
    static let noTaskersFound            = "No attorneys found"
    static let taskerNotAvailable        = "Attorney not available"
    static let areYouSureWantHireTasker  = "Are you sure you want to retain this attorney?"
    static let taskerSignupDescription   = "You need to upload your bar license, credentials, and practice-area information in your profile."
    #else
    static let tasker                    = "Tasker"
    static let taskers                   = "Taskers"
    static let taskerLogin               = "Tasker login"
    static let becomeTasker              = "Become a Tasker"
    static let loginAsTasker             = "Login as\nTasker"
    static let signupAsTasker            = "Signup as\nTasker"
    static let reviewToTasker            = "Review to Tasker"
    static let rewardToTasker            = "Reward to Tasker"
    static let tipsToTasker              = "Tips to tasker"
    static let noTaskersFound            = "No taskers found"
    static let taskerNotAvailable        = "Tasker not available"
    static let areYouSureWantHireTasker  = "Are you confirm, want to hire this tasker?"
    static let taskerSignupDescription   = "You need to upload service, certificate and portfolio information in profile"
    #endif

    // MARK: - Matter (was: "task")

    #if LEXAYUDA
    static let task                    = "Matter"
    static let tasks                   = "Matters"
    static let myTasks                 = "My Matters"
    static let allTasks                = "All matters"
    static let recentTasks             = "Recent matters"
    static let upcomingTasks           = "Upcoming matters"
    static let totalTask               = "Total matters"
    static let acceptedTask            = "Accepted matter"
    static let completedTask           = "Completed matter"
    static let editTask                = "Edit matter"
    static let taskPrice               = "Matter fee"
    static let taskName                = "Matter name"
    static let taskImages              = "Supporting documents"
    static let jobDetails              = "Matter details"
    static let amendYourTasks          = "Amend your matters"
    static let taskAndEarns            = "Matters & Earnings"
    static let hideTasksAndProfile     = "Hide your matters and profile"
    static let enterYourTaskDetails    = "Enter your matter details"
    static let enterTheDetailsOfYourTask = "Enter the details of your matter"
    static let numberOfCompletedTasks  = "# of completed matters"
    static let shareOtpToTasker        = "Share this OTP with the attorney after your matter is completed."
    #else
    static let task                    = "Task"
    static let tasks                   = "Tasks"
    static let myTasks                 = "My Tasks"
    static let allTasks                = "All Tasks"
    static let recentTasks             = "Recent tasks"
    static let upcomingTasks           = "Upcoming Tasks"
    static let totalTask               = "Total task"
    static let acceptedTask            = "Accepted task"
    static let completedTask           = "Completed task"
    static let editTask                = "Edit Task"
    static let taskPrice               = "Task price"
    static let taskName                = "Task Name"
    static let taskImages              = "Task images"
    static let jobDetails              = "Task Details"
    static let amendYourTasks          = "Amend your tasks"
    static let taskAndEarns            = "Task  & Earns"
    static let hideTasksAndProfile     = "Hide your Tasks and Profile"
    static let enterYourTaskDetails    = "Enter your task details"
    static let enterTheDetailsOfYourTask = "Enter the details of your task"
    static let numberOfCompletedTasks  = "# of completed tasks"
    static let shareOtpToTasker        = "Share this OTP to tasker after completed your task"
    #endif

    // MARK: - Consultation (was: "booking")

    #if LEXAYUDA
    static let booking                 = "Consultation"
    static let bookings                = "Consultations"
    static let myBookings              = "My consultations"
    static let bookNow                 = "Book consultation"
    static let bookingAmount           = "Consultation fee"
    static let bookingConfirmation     = "Consultation confirmation"
    static let bookingDetails          = "Consultation details"
    static let bookingId               = "Consultation ID"
    static let noBookingsFound         = "No consultations found"
    static let preBooking              = "Pre-consultation"
    static let forYourBooking          = "for your consultation"
    static let amendYourBookings       = "Amend your consultations"
    static let mobileMandatoryForBooking = "A mobile number is required to book a consultation. Would you like to add it now?"
    static let paymentNotDoneCloseConfirm = "Consultation created. Payment is pending. Are you sure you want to close?"
    static let adminApprovalDescription   = "Your account is awaiting admin approval and so cannot book a consultation yet."
    #else
    static let booking                 = "Booking"
    static let bookings                = "Bookings"
    static let myBookings              = "My Bookings"
    static let bookNow                 = "Book now"
    static let bookingAmount           = "Booking Amount"
    static let bookingConfirmation     = "Booking confirmation"
    static let bookingDetails          = "Booking Details"
    static let bookingId               = "Booking Id"
    static let noBookingsFound         = "No bookings found"
    static let preBooking              = "Pre booking"
    static let forYourBooking          = "for your booking"
    static let amendYourBookings       = "Amend your bookings"
    static let mobileMandatoryForBooking = "Mobile number is mandatory for booking. Like to add now?"
    static let paymentNotDoneCloseConfirm = "Booking created. Payment is pending, Are you sure want to close?"
    static let adminApprovalDescription   = "Your account is waiting for admin approval and so cannot book anyone currently"
    #endif

    // MARK: - Retain (was: "hire")

    #if LEXAYUDA
    static let hire = "Retain"
    #else
    static let hire = "Hire"
    #endif

    // MARK: - Credentials (was: "portfolio")

    #if LEXAYUDA
    static let portfolio               = "Credentials"
    static let myPortfolio             = "My credentials"
    static let uploadPortfolioImages   = "Upload your credentials"
    static let makeChangesToPortfolio  = "Update your credentials"
    #else
    static let portfolio               = "Portfolio"
    static let myPortfolio             = "My Portfolio"
    static let uploadPortfolioImages   = "Upload your portfolio images"
    static let makeChangesToPortfolio  = "Make changes to your Portfolio"
    #endif

    // MARK: - Practice area (was: "category")

    #if LEXAYUDA
    static let category              = "Practice area"
    static let categories            = "Practice areas"
    static let selectCategories      = "Select practice areas"
    static let categoryNotAvailable  = "Practice area not available"
    #else
    static let category              = "Category"
    static let categories            = "Categories"
    static let selectCategories      = "Select categories"
    static let categoryNotAvailable  = "Category not available"
    #endif

    // MARK: - Matter (was: "need") / Case (was: "job")

    #if LEXAYUDA
    static let postYourNeeds = "Post your matter"
    static let enterYourNeed = "Describe your matter"
    static let myNeeds       = "My matters"
    static let modifyNeeds   = "Modify your matters"
    static let noNeedsFound  = "No matters found"
    static let userNeeds     = "Client matters"
    static let searchNeeds   = "Search matters"
    static let jobs          = "Cases"
    #else
    static let postYourNeeds = "Post Your Jobs"
    static let enterYourNeed = "Enter your need"
    static let myNeeds       = "My Jobs"
    static let modifyNeeds   = "Modify your jobs"
    static let noNeedsFound  = "No jobs found"
    static let userNeeds     = "User jobs"
    static let searchNeeds   = "Search for jobs"
    static let jobs          = "Jobs"
    #endif

    // MARK: - Fee (was: "quote" / "price")

    #if LEXAYUDA
    static let quotePrice      = "Fee quote"
    static let quoteYourPrice  = "Quote your fee"
    static let askPrice        = "Asked fee:"
    static let requestQuoted   = "Fee quoted"
    static let quotedPrice     = "quoted fee"
    #else
    static let quotePrice      = "Quote Price"
    static let quoteYourPrice  = "Quote your price"
    static let askPrice        = "Ask Price:"
    static let requestQuoted   = "Request quoted"
    static let quotedPrice     = "quoted price"
    #endif

    // MARK: - Share copy

    #if LEXAYUDA
    static let shareAppDescription = "Find and retain a trusted attorney on LexOne — consultations, practice areas, and secure payment, all in one app."
    #else
    static let shareAppDescription = "Find trusted taskers for every job on LexOne — bookings, services, and secure payment, all in one app."
    #endif
}
