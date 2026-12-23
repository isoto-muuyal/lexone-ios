import UIKit

final class RequiredPasswordChangePage: UIViewController {
    private let currentPassword = UITextField()
    private let newPassword = UITextField()
    private let confirmPassword = UITextField()
    private let submitButton = UIButton(type: .system)
    private let api = BaseAPI()

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        navigationItem.hidesBackButton = true
        isModalInPresentation = true
        let title = UILabel()
        title.text = "Change your temporary password"
        title.font = .boldSystemFont(ofSize: 22)
        title.numberOfLines = 0
        let explanation = UILabel()
        explanation.text = "Choose a new password to continue."
        explanation.numberOfLines = 0
        [currentPassword, newPassword, confirmPassword].enumerated().forEach { index, field in
            field.borderStyle = .roundedRect
            field.isSecureTextEntry = true
            field.textContentType = index == 0 ? .password : .newPassword
            field.placeholder = ["Temporary password", "New password", "Confirm new password"][index]
            field.accessibilityLabel = field.placeholder
        }
        submitButton.setTitle("Change password", for: .normal)
        submitButton.titleLabel?.font = .boldSystemFont(ofSize: 17)
        submitButton.backgroundColor = PRIMARY_COLOR
        submitButton.setTitleColor(.white, for: .normal)
        submitButton.layer.cornerRadius = 8
        submitButton.heightAnchor.constraint(equalToConstant: 50).isActive = true
        submitButton.addTarget(self, action: #selector(submit), for: .touchUpInside)
        let stack = UIStackView(arrangedSubviews: [title, explanation, currentPassword, newPassword, confirmPassword, submitButton])
        stack.axis = .vertical
        stack.spacing = 16
        stack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 24),
            stack.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -24),
            stack.centerYAnchor.constraint(equalTo: view.safeAreaLayoutGuide.centerYAnchor)
        ])
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        if LocalDefault.shared.accessToken() == nil {
            let alert = UIAlertController(title: "Sign in again", message: "The temporary password session has expired. Sign in with your temporary password to continue.", preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "Sign in", style: .default) { _ in
                LocalDefault.shared.logOut()
                appDelegate.setInitialViewController()
            })
            present(alert, animated: true)
        }
    }

    @objc private func submit() {
        guard let old = currentPassword.text, old.count >= 6,
              let replacement = newPassword.text, replacement.count >= 6,
              replacement == confirmPassword.text else {
            Utility.shared.showAlert(msg: "password_validation")
            return
        }
        let path = (LocalDefault.shared.isUser() ?? true) ? USER_CHANGE_PASSWORD : TASKER_CHANGE_PASSWORD
        let body: Parameters = ["user_id": LocalDefault.shared.userID() ?? "", "current_password": old, "new_password": replacement]
        let previousInfo = LocalDefault.shared.userInfo()
        api.baseService(subURl: path, params: body) { [weak self] response in
            guard let self = self else { return }
            let payload = response.value as? [String: Any]
            if payload?["status_code"] as? Int == 200 {
                LocalDefault.shared.setPasswordChangeRequired(false)
                if let data = previousInfo,
                   var info = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
                    info["must_change_password"] = false
                    if let updated = try? JSONSerialization.data(withJSONObject: info) { LocalDefault.shared.setUser(data: updated) }
                }
                appDelegate.setInitialViewController()
            } else {
                Utility.shared.showAlert(msg: (payload?["message"] as? String) ?? "something_went_wrong")
            }
        }
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        if LocalDefault.shared.requiresPasswordChange(), navigationController?.viewControllers.contains(self) == false {
            DispatchQueue.main.async { appDelegate.setInitialViewController() }
        }
    }
}
