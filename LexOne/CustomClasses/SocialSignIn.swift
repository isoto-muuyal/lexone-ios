//
//  SocialSignIn.swift
//  LexOne
//
//  Shared Google / Apple sign-in helpers for LoginPage and SignupPage.
//  The provider identity token (`idToken`) is sent to `user/socialsignin` as `id_token`
//  so the backend can verify it instead of trusting login_id/email from the client.
//

import UIKit
import GoogleSignIn
import AuthenticationServices

struct SocialIdentity {
    let loginType: String      // "google" | "apple"
    let loginId: String
    let idToken: String
    let email: String?
    let name: String?
    let imageURL: URL?
}

enum SocialSignInError: Error {
    case missingToken
}

enum SocialSignIn {

    /// Runs the Google flow. `completion` is not called when the user cancels.
    static func google(from presenter: UIViewController, completion: @escaping (Result<SocialIdentity, Error>) -> Void) {
        GIDSignIn.sharedInstance.signIn(withPresenting: presenter) { result, error in
            if let error = error {
                if (error as NSError).code == GIDSignInError.canceled.rawValue { return }
                print("GOOGLE SIGN IN ERROR \(error.localizedDescription)")
                completion(.failure(error))
                return
            }
            guard let user = result?.user,
                  let userId = user.userID,
                  let idToken = user.idToken?.tokenString else {
                completion(.failure(SocialSignInError.missingToken))
                return
            }
            let imageURL = (user.profile?.hasImage ?? false) ? user.profile?.imageURL(withDimension: 200) : nil
            completion(.success(SocialIdentity(
                loginType: "google",
                loginId: userId,
                idToken: idToken,
                email: user.profile?.email,
                name: user.profile?.name,
                imageURL: imageURL)))
        }
    }

    /// Starts the Apple flow; results arrive on the delegate passed in.
    static func startApple(delegate: ASAuthorizationControllerDelegate & ASAuthorizationControllerPresentationContextProviding) {
        let request = ASAuthorizationAppleIDProvider().createRequest()
        request.requestedScopes = [.fullName, .email]
        let controller = ASAuthorizationController(authorizationRequests: [request])
        controller.delegate = delegate
        controller.presentationContextProvider = delegate
        controller.performRequests()
    }

    /// Maps an Apple authorization to an identity. Apple returns email/name only on the
    /// first authorization, so both are optional.
    static func apple(_ authorization: ASAuthorization) -> Result<SocialIdentity, Error> {
        guard let credential = authorization.credential as? ASAuthorizationAppleIDCredential,
              let tokenData = credential.identityToken,
              let idToken = String(data: tokenData, encoding: .utf8) else {
            return .failure(SocialSignInError.missingToken)
        }
        let parts = [credential.fullName?.givenName, credential.fullName?.familyName].compactMap { $0 }
        let name = parts.isEmpty ? nil : parts.joined(separator: " ")
        return .success(SocialIdentity(
            loginType: "apple",
            loginId: credential.user,
            idToken: idToken,
            email: credential.email,
            name: name,
            imageURL: nil))
    }

    /// True for user-cancelled Apple sheets, which should not show an error.
    static func isAppleCancel(_ error: Error) -> Bool {
        return (error as? ASAuthorizationError)?.code == .canceled
    }

    /// Uploads the provider profile photo for a new account. Failures are logged, not fatal.
    static func uploadProfileImage(from url: URL?) {
        guard let url = url else { return }
        DispatchQueue.global().async {
            guard let data = try? Data(contentsOf: url),
                  let imageData = UIImage(data: data)?.jpegData(compressionQuality: 0.5) else {
                print("SOCIAL profile image download failed: \(url)")
                return
            }
            BaseAPI().upload(sub_url: USER_PICTURE_UPLOAD, image: imageData, type: "image", onSuccess: { _ in })
        }
    }

    static func showFailure() {
        Utility.shared.showAlert(msg: "something_went_wrong")
    }
}
