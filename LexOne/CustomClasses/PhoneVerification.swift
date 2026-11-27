//
//  PhoneVerification.swift
//  LexOne
//
//  Native Firebase phone verification (number -> SMS code -> sign in).
//  Replaces the FirebaseUI phone screen, which hid the real Firebase error
//  behind a generic message and could hang/run out of memory on iOS 26.
//

import UIKit
import FirebaseAuth

final class PhoneVerification {
    static let shared = PhoneVerification()
    private init() {}

    private static let DEFAULT_COUNTRY_PREFIX = "+52 "

    /// Presents the flow on `presenter`. `completion` is called only on success,
    /// with the signed-in Firebase result (user.phoneNumber is the verified number).
    func start(from presenter: UIViewController, completion: @escaping (AuthDataResult) -> Void) {
        askPhoneNumber(from: presenter, prefill: PhoneVerification.DEFAULT_COUNTRY_PREFIX, completion: completion)
    }

    // MARK: - Steps

    private func askPhoneNumber(from presenter: UIViewController, prefill: String, completion: @escaping (AuthDataResult) -> Void) {
        let alert = UIAlertController(
            title: text("mobile_number", fallback: "Mobile number"),
            message: text("phone_verification_hint", fallback: "Include the country code, e.g. +52 614 123 4567"),
            preferredStyle: .alert)
        alert.addTextField { field in
            field.keyboardType = .phonePad
            field.textContentType = .telephoneNumber
            field.text = prefill
        }
        alert.addAction(UIAlertAction(title: text("cancel", fallback: "Cancel"), style: .cancel))
        alert.addAction(UIAlertAction(title: text("send_code", fallback: "Send code"), style: .default) { [weak self, weak presenter] _ in
            guard let self = self, let presenter = presenter else { return }
            let raw = alert.textFields?.first?.text ?? ""
            let phone = "+" + raw.filter { $0.isNumber }
            self.sendCode(to: phone, from: presenter, completion: completion)
        })
        presenter.present(alert, animated: true)
    }

    private func sendCode(to phone: String, from presenter: UIViewController, completion: @escaping (AuthDataResult) -> Void) {
        PhoneAuthProvider.provider().verifyPhoneNumber(phone, uiDelegate: nil) { [weak self, weak presenter] verificationID, error in
            guard let self = self, let presenter = presenter else { return }
            DispatchQueue.main.async {
                if let error = error {
                    self.report(error, step: "verifyPhoneNumber", from: presenter) {
                        self.askPhoneNumber(from: presenter, prefill: phone, completion: completion)
                    }
                    return
                }
                guard let verificationID = verificationID else { return }
                self.askCode(phone: phone, verificationID: verificationID, from: presenter, completion: completion)
            }
        }
    }

    private func askCode(phone: String, verificationID: String, from presenter: UIViewController, completion: @escaping (AuthDataResult) -> Void) {
        let alert = UIAlertController(
            title: text("verification_code", fallback: "Verification code"),
            message: phone,
            preferredStyle: .alert)
        alert.addTextField { field in
            field.keyboardType = .numberPad
            field.textContentType = .oneTimeCode
        }
        alert.addAction(UIAlertAction(title: text("cancel", fallback: "Cancel"), style: .cancel))
        alert.addAction(UIAlertAction(title: text("verify", fallback: "Verify"), style: .default) { [weak self, weak presenter] _ in
            guard let self = self, let presenter = presenter else { return }
            let code = (alert.textFields?.first?.text ?? "").filter { $0.isNumber }
            let credential = PhoneAuthProvider.provider().credential(withVerificationID: verificationID, verificationCode: code)
            Auth.auth().signIn(with: credential) { result, error in
                DispatchQueue.main.async {
                    if let error = error {
                        self.report(error, step: "signIn", from: presenter) {
                            self.askCode(phone: phone, verificationID: verificationID, from: presenter, completion: completion)
                        }
                        return
                    }
                    if let result = result {
                        completion(result)
                    }
                }
            }
        })
        presenter.present(alert, animated: true)
    }

    // MARK: - Helpers

    private func report(_ error: Error, step: String, from presenter: UIViewController, retry: @escaping () -> Void) {
        let nsError = error as NSError
        let underlying = nsError.userInfo[NSUnderlyingErrorKey] as? NSError
        print("PHONE AUTH ERROR step=\(step) code=\(nsError.code) \(nsError.localizedDescription) underlying=\(underlying?.code ?? 0) \(underlying?.userInfo ?? [:])")

        let alert = UIAlertController(title: text("alert", fallback: "Alert"), message: nsError.localizedDescription, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: text("cancel", fallback: "Cancel"), style: .cancel))
        alert.addAction(UIAlertAction(title: text("try_again", fallback: "Try again"), style: .default) { _ in retry() })
        presenter.present(alert, animated: true)
    }

    private func text(_ key: String, fallback: String) -> String {
        return (Utility.shared.Json().value(forKey: key) as? String) ?? fallback
    }
}
