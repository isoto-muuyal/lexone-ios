//
//  CedulaVerificationPage.swift
//  LexOne
//
//  Lawyer sign-up step: verify the cédula profesional against SEP before the account exists.
//    1. The lawyer picks the PDF of their cédula (electronic cédula or a scan).
//    2. POST cedula/verify (multipart: file, name, optional cedula_number) on the mobile API.
//       The API reads the number from the PDF, looks it up in SEP and compares the name.
//    3. On success the SEP data is shown and `onVerified` returns the verification token,
//       which TaskerSignup sends as `cedula_token` in tasker/signup (valid 1 hour).
//  If the PDF has no readable number (scan/photo) the API answers CEDULA_NUMBER_NOT_FOUND and
//  the number field is shown. Contract: LexOneWeb-API/CedulaVerification.md
//

import UIKit
import Alamofire
import UniformTypeIdentifiers

let CEDULA_VERIFY_API = "cedula/verify"

struct CedulaInfo: Decodable {
    let numero: String?
    let nombre_completo: String?
    let profesion: String?
    let institucion: String?
    let anio_registro: Int?
}

struct CedulaVerifyResponse: Decodable {
    let status_code: Int?
    let error_code: String?
    let message: String?
    let verification_token: String?
    let cedula: CedulaInfo?
}

final class CedulaVerificationPage: UIViewController, UIDocumentPickerDelegate, UITextFieldDelegate {

    /// Name typed in the sign-up form; it must match the cédula holder.
    var fullName: String = ""
    /// Called with the verification token after a successful check.
    var onVerified: ((String) -> Void)?

    private static let maxPdfBytes = 5 * 1024 * 1024

    private let scrollView = UIScrollView()
    private let stack = UIStackView()
    private let introLbl = UILabel()
    private let nameLbl = UILabel()
    private let pickBtn = UIButton(type: .system)
    private let fileLbl = UILabel()
    private let numberHintLbl = UILabel()
    private let numberTF = UITextField()
    private let verifyBtn = UIButton(type: .system)
    private let resultLbl = UILabel()
    private let continueBtn = UIButton(type: .system)
    private let loader = UIActivityIndicatorView(style: .medium)

    private var pdfData: Data?
    private var pdfName = "cedula.pdf"
    private var verificationToken: String?

    private func text(_ key: String, _ fallback: String) -> String {
        return Utility.shared.localized(key, fallback: fallback)
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .white
        title = text("cedula_title", "Cédula profesional")
        navigationItem.leftBarButtonItem = UIBarButtonItem(barButtonSystemItem: .cancel, target: self, action: #selector(cancelTapped))
        setupUI()
    }

    private func setupUI() {
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        scrollView.keyboardDismissMode = .interactive
        view.addSubview(scrollView)

        stack.axis = .vertical
        stack.spacing = 14
        stack.translatesAutoresizingMaskIntoConstraints = false
        scrollView.addSubview(stack)

        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            stack.topAnchor.constraint(equalTo: scrollView.contentLayoutGuide.topAnchor, constant: 20),
            stack.leadingAnchor.constraint(equalTo: scrollView.frameLayoutGuide.leadingAnchor, constant: 20),
            stack.trailingAnchor.constraint(equalTo: scrollView.frameLayoutGuide.trailingAnchor, constant: -20),
            stack.bottomAnchor.constraint(equalTo: scrollView.contentLayoutGuide.bottomAnchor, constant: -20)
        ])

        introLbl.numberOfLines = 0
        introLbl.font = normalReg
        introLbl.textColor = TEXT_BLACK_COLOR
        introLbl.text = text("cedula_intro", "Para crear tu cuenta de abogado verificamos tu cédula profesional en el Registro Nacional de Profesionistas (SEP). Sube el PDF de tu cédula.")

        nameLbl.numberOfLines = 0
        nameLbl.font = subBold
        nameLbl.textColor = TEXT_BLACK_COLOR
        nameLbl.text = "\(text("cedula_name_label", "Nombre a verificar")): \(fullName)"

        styleButton(pickBtn, title: text("cedula_pick_pdf", "Seleccionar PDF"), filled: false)
        pickBtn.addTarget(self, action: #selector(pickTapped), for: .touchUpInside)

        fileLbl.font = smallReg
        fileLbl.textColor = .darkGray
        fileLbl.numberOfLines = 0
        fileLbl.text = text("cedula_no_file", "Ningún archivo seleccionado")

        numberHintLbl.numberOfLines = 0
        numberHintLbl.font = smallReg
        numberHintLbl.textColor = .darkGray
        numberHintLbl.text = text("cedula_number_hint", "No pudimos leer el número en el PDF. Escribe el número de tu cédula.")
        numberHintLbl.isHidden = true

        numberTF.borderStyle = .roundedRect
        numberTF.keyboardType = .numberPad
        numberTF.placeholder = text("cedula_number_placeholder", "Número de cédula")
        numberTF.font = headReg
        numberTF.delegate = self
        numberTF.isHidden = true
        numberTF.heightAnchor.constraint(equalToConstant: 44).isActive = true

        styleButton(verifyBtn, title: text("cedula_verify", "Verificar cédula"), filled: true)
        verifyBtn.addTarget(self, action: #selector(verifyTapped), for: .touchUpInside)
        verifyBtn.isEnabled = false
        verifyBtn.alpha = 0.5

        resultLbl.numberOfLines = 0
        resultLbl.font = normalReg
        resultLbl.textColor = TEXT_BLACK_COLOR
        resultLbl.isHidden = true

        styleButton(continueBtn, title: text("cedula_continue", "Continuar con el registro"), filled: true)
        continueBtn.addTarget(self, action: #selector(continueTapped), for: .touchUpInside)
        continueBtn.isHidden = true

        loader.hidesWhenStopped = true

        [introLbl, nameLbl, pickBtn, fileLbl, numberHintLbl, numberTF, verifyBtn, loader, resultLbl, continueBtn].forEach {
            stack.addArrangedSubview($0)
        }
    }

    private func styleButton(_ button: UIButton, title: String, filled: Bool) {
        button.setTitle(title, for: .normal)
        button.titleLabel?.font = headBold
        button.layer.cornerRadius = 10
        button.heightAnchor.constraint(equalToConstant: 48).isActive = true
        if filled {
            button.backgroundColor = PRIMARY_COLOR
            button.setTitleColor(.white, for: .normal)
        } else {
            button.backgroundColor = .clear
            button.setTitleColor(PRIMARY_COLOR, for: .normal)
            button.layer.borderWidth = 1
            button.layer.borderColor = PRIMARY_COLOR?.cgColor
        }
    }

    // MARK: actions

    @objc private func cancelTapped() {
        dismiss(animated: true)
    }

    @objc private func pickTapped() {
        let picker = UIDocumentPickerViewController(forOpeningContentTypes: [UTType.pdf], asCopy: true)
        picker.delegate = self
        picker.allowsMultipleSelection = false
        present(picker, animated: true)
    }

    func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
        guard let url = urls.first else { return }
        do {
            let data = try Data(contentsOf: url)
            guard data.count <= CedulaVerificationPage.maxPdfBytes else {
                showMessage(text("cedula_file_too_large", "El archivo es demasiado grande (máximo 5 MB)."))
                return
            }
            pdfData = data
            pdfName = url.lastPathComponent
            fileLbl.text = pdfName
            resetResult()
            verifyBtn.isEnabled = true
            verifyBtn.alpha = 1
        } catch {
            showMessage(text("cedula_file_unreadable", "No pudimos abrir el archivo. Intenta con otro PDF."))
        }
    }

    @objc private func verifyTapped() {
        view.endEditing(true)
        guard let data = pdfData else { return }
        let typedNumber = numberTF.text?.trimmingCharacters(in: .whitespaces) ?? ""
        if !numberTF.isHidden && !(4...10).contains(typedNumber.count) {
            showMessage(text("cedula_number_invalid", "El número de cédula debe tener de 4 a 10 dígitos."))
            return
        }
        guard Utility.shared.isConnectedToNetwork() else { return }
        upload(data: data, number: numberTF.isHidden ? nil : typedNumber)
    }

    @objc private func continueTapped() {
        guard let token = verificationToken else { return }
        dismiss(animated: true) { [onVerified] in
            onVerified?(token)
        }
    }

    // MARK: network

    private func upload(data: Data, number: String?) {
        guard let url = URL(string: API_BASE_URL + CEDULA_VERIFY_API) else { return }
        setLoading(true)
        let fields: [String: String] = number.map { ["name": fullName, "cedula_number": $0] } ?? ["name": fullName]
        let headers: HTTPHeaders = ["Accept-Language": Utility.shared.languageCode()]
        AF.upload(multipartFormData: { form in
            form.append(data, withName: "file", fileName: self.pdfName, mimeType: "application/pdf")
            for (key, value) in fields {
                if let valueData = value.data(using: .utf8) {
                    form.append(valueData, withName: key)
                }
            }
        }, to: url, headers: headers, requestModifier: { $0.timeoutInterval = 45 })
        .responseData { [weak self] response in
            guard let self = self else { return }
            self.setLoading(false)
            switch response.result {
            case .success(let body):
                do {
                    let result = try JSONDecoder().decode(CedulaVerifyResponse.self, from: body)
                    self.handle(result)
                } catch {
                    self.showMessage(self.text("cedula_service_unavailable", "No pudimos verificar la cédula en este momento. Intenta más tarde."))
                }
            case .failure:
                self.showMessage(self.text("cedula_service_unavailable", "No pudimos verificar la cédula en este momento. Intenta más tarde."))
            }
        }
    }

    private func handle(_ result: CedulaVerifyResponse) {
        if result.status_code == 200, let token = result.verification_token {
            verificationToken = token
            let cedula = result.cedula
            resultLbl.text = [
                "✓ \(text("cedula_verified", "Cédula verificada"))",
                cedula?.nombre_completo ?? "",
                "\(text("cedula_number_label", "Cédula")): \(cedula?.numero ?? "")",
                cedula?.profesion ?? "",
                cedula?.institucion ?? ""
            ].filter { !$0.isEmpty }.joined(separator: "\n")
            resultLbl.textColor = UIColor(red: 16.0/255.0, green: 140.0/255.0, blue: 100.0/255.0, alpha: 1)
            resultLbl.isHidden = false
            continueBtn.isHidden = false
            verifyBtn.isHidden = true
            pickBtn.isEnabled = false
            numberTF.isEnabled = false
            return
        }

        switch result.error_code {
        case "CEDULA_NUMBER_NOT_FOUND":
            numberHintLbl.isHidden = false
            numberTF.isHidden = false
            numberTF.becomeFirstResponder()
        case "CEDULA_NUMBER_MISMATCH":
            showMessage(text("cedula_number_mismatch", "El número no coincide con el del PDF."))
        case "CEDULA_NOT_FOUND":
            showMessage(text("cedula_not_found", "No encontramos esa cédula en el Registro Nacional de Profesionistas."))
        case "CEDULA_NAME_MISMATCH":
            let holder = result.cedula?.nombre_completo ?? ""
            showMessage("\(text("cedula_name_mismatch", "El nombre no coincide con el de la cédula. Usa tu nombre como aparece en ella:")) \(holder)")
        case "CEDULA_NOT_LAW_PROFESSION":
            showMessage(text("cedula_not_law", "La cédula no corresponde a una licenciatura en Derecho."))
        case "CEDULA_ALREADY_REGISTERED":
            showMessage(text("cedula_already_registered", "Esta cédula ya está registrada en otra cuenta."))
        case "CEDULA_FILE_INVALID", "CEDULA_FILE_TOO_LARGE":
            showMessage(text("cedula_file_invalid", "Sube el PDF de tu cédula (máximo 5 MB)."))
        case "CEDULA_TOO_MANY_ATTEMPTS":
            showMessage(text("cedula_too_many", "Demasiados intentos. Intenta de nuevo en unos minutos."))
        default:
            showMessage(Utility.shared.lawyerWording(result.message ?? text("cedula_service_unavailable", "No pudimos verificar la cédula en este momento. Intenta más tarde.")))
        }
    }

    // MARK: helpers

    private func resetResult() {
        verificationToken = nil
        resultLbl.isHidden = true
        continueBtn.isHidden = true
        verifyBtn.isHidden = false
    }

    private func setLoading(_ loading: Bool) {
        if loading { loader.startAnimating() } else { loader.stopAnimating() }
        verifyBtn.isEnabled = !loading
        pickBtn.isEnabled = !loading
    }

    private func showMessage(_ message: String) {
        let alert = UIAlertController(title: text("alert", "Aviso"), message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: text("ok", "OK"), style: .cancel))
        present(alert, animated: true)
    }

    func textField(_ textField: UITextField, shouldChangeCharactersIn range: NSRange, replacementString string: String) -> Bool {
        let current = (textField.text ?? "") as NSString
        let updated = current.replacingCharacters(in: range, with: string)
        return updated.count <= 10 && updated.allSatisfy { $0.isNumber }
    }
}
