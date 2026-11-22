//
//  LoginPage.swift
//  LexOne
//
//  Originally created by Roby on 26/08/20.
//  Rebranded to LexOne — Copyright © 2024 LexOne. All rights reserved.
//

import UIKit
import FBSDKLoginKit
import Firebase
import FirebaseAuthUI
import FirebasePhoneAuthUI
import AuthenticationServices
import GoogleSignIn
import MaterialComponents

class LoginPage: UIViewController ,UITextFieldDelegate,ASAuthorizationControllerDelegate,ASAuthorizationControllerPresentationContextProviding{
    
    @IBOutlet weak var mobileNumberButton: UIButton!
    @IBOutlet var emailTF: UITextField!
    @IBOutlet var passwordTF: UITextField!
    @IBOutlet var submitBtn: UIButton!
    @IBOutlet var loginLbl: UILabel!
    @IBOutlet var signupLbl: UILabel!
    @IBOutlet var orLbl: UILabel!
    @IBOutlet var forgotBtn: UIButton!
    @IBOutlet var appleBtn: UIButton!
    @IBOutlet var socialInfoView: UIView!
    @IBOutlet var navigationView: UIView!
    @IBOutlet var scrollView: UIScrollView!
    @IBOutlet var loginView: UIView!
    @IBOutlet var loginSwitchBtn: UIButton!
    @IBOutlet var fbBtn: UIButton!
    
    @IBOutlet var arrowIcon: UIImageView!
    @IBOutlet var googleBtn: UIButton!
    var login_type = String()
    var login_id = String()
    var isAgree = false
    let apiObj = BaseAPI()
    var profile_url:URL?
    
    override func viewDidLoad() {
        super.viewDidLoad()
        // Do any additional setup after loading the view.
        self.initialSetup()
    }
    override func viewDidLayoutSubviews() {
        self.scrollView.contentSize = CGSize.init(width: FULL_WIDTH, height: self.signupLbl.frame.origin.y+50)
        self.navigationView.bottomRadius()
        self.checkRTL()
        
        //if mobile login addon means
        self.socialInfoView.frame.origin.y = self.loginView.frame.maxY + 20
        
        
       // self.socialInfoView.frame.origin.y = (self.loginView.frame.origin.y+self.loginView.frame.height-10)
        self.fbBtn.isHidden = true
    }
    override func viewWillAppear(_ animated: Bool) {
        self.updateTheme()
    }
    override var preferredStatusBarStyle: UIStatusBarStyle {
        return .lightContent
    }
    func checkRTL()  {
        if Utility.shared.isRTL(){
            self.view.transform = CGAffineTransform(scaleX: -1, y: 1)
            self.submitBtn.transform = CGAffineTransform(scaleX: -1, y: 1)
            self.emailTF.transform = CGAffineTransform(scaleX: -1, y: 1)
            self.passwordTF.transform = CGAffineTransform(scaleX: -1, y: 1)
            self.loginLbl.transform = CGAffineTransform(scaleX: -1, y: 1)
            self.signupLbl.transform = CGAffineTransform(scaleX: -1, y: 1)
            self.forgotBtn.transform = CGAffineTransform(scaleX: -1, y: 1)
            self.appleBtn.transform = CGAffineTransform(scaleX: -1, y: 1)
            self.fbBtn.transform = CGAffineTransform(scaleX: -1, y: 1)
            self.googleBtn.transform = CGAffineTransform(scaleX: -1, y: 1)
            self.loginSwitchBtn.transform = CGAffineTransform(scaleX: -1, y: 1)
            self.orLbl.transform = CGAffineTransform(scaleX: -1, y: 1)
            self.navigationView.transform = CGAffineTransform(scaleX: -1, y: 1)
//            self.loginSwitchBtn.frame.origin.x = FULL_WIDTH - 190
            self.loginLbl.frame.origin.x = 20
            self.loginLbl.textAlignment = .right
            self.emailTF.textAlignment = .right
            self.passwordTF.textAlignment = .right
            self.loginSwitchBtn.contentHorizontalAlignment = .left
            self.forgotBtn.contentHorizontalAlignment = .left
            
        }
    }
    //initial setup
    func initialSetup() {
        self.scrollView.contentInsetAdjustmentBehavior = .never        
        self.navigationController?.navigationBar.isHidden = true
        self.navigationView.backgroundColor = PRIMARY_COLOR
        let arrowImg = #imageLiteral(resourceName: "right_arrow").withRenderingMode(.alwaysTemplate)
        self.arrowIcon.image = arrowImg
        self.arrowIcon.tintColor =  PRIMARY_COLOR
        self.addLoader()
        self.login_type = "email"
        self.emailTF.config(color: TEXT_BLACK_COLOR!, font: headReg, align: .left, place: "email")
        self.passwordTF.config(color: TEXT_BLACK_COLOR!, font: headReg, align: .left, place: "password")
        self.orLbl.config(color: TEXT_BLACK_COLOR!, font: smallReg, align: .center, text: "or")
        self.submitBtn.config(color: .white, font: headBold, align: .center, title: "login")
        self.forgotBtn.config(color: TEXT_BLACK_COLOR!, font: subBold, align: .right, title: "forgot_password")
        self.mobileNumberButton.config(color: PRIMARY_COLOR!, font: subBold, align: .center, title: "login_with_mobile_number")
        
        
        // MARK: MOBILE LOGIN WITH OTP
        self.mobileNumberButton.isHidden = true
         

        self.submitBtn.radius(value: 10)
        self.submitBtn.backgroundColor = PRIMARY_COLOR
        //signup lbl
        self.signupLbl.config(color: TEXT_BLACK_COLOR!, font: subBold, align: .center, text: "")
        let loginText = "\(Utility.shared.Json().value(forKey: "dont_account_already") as! String) \(Utility.shared.Json().value(forKey: "signup") as! String)"
        self.signupLbl.setCustom(fullTxt: loginText, activeTxt: (Utility.shared.Json().value(forKey: "signup") as! String), color: PRIMARY_COLOR!)
        signupLbl.addGestureRecognizer(UITapGestureRecognizer(target:self, action: #selector(tapSignup(gesture:))))
        
        if #available(iOS 13.0, *) {
        }else{
            self.appleBtn.isHidden = true
        }
        //config goole
        
        self.checkIsUser()
        self.checkRTL()
    }
    
    func checkIsUser()  {
        if !LocalDefault().isUser()!{
            LocalDefault().setRole(type: "tasker")
            self.socialInfoView.isHidden = true
            self.loginSwitchBtn.config(color: PRIMARY_COLOR!, font: subBold, align: .right, title: "user_login")
            // Mobile Number Addon change layout
            self.signupLbl.frame.origin.y = self.mobileNumberButton.frame.origin.y + self.mobileNumberButton.frame.size.height
            
            self.signupLbl.frame.origin.y = self.loginView.frame.origin.y + self.loginView.frame.size.height + 13
            self.loginLbl.config(color: TEXT_BLACK_COLOR!, font: highBold, align: .left, text: "login_with_tasker")
        }else{
            LocalDefault().setRole(type: "user")
            self.socialInfoView.isHidden = false
            self.loginSwitchBtn.config(color: RED_COLOR!, font: subBold, align: .right, title: "tasker_login")
            self.signupLbl.frame.origin.y = self.socialInfoView.frame.maxY + 20
            //self.signupLbl.frame.origin.y = self.socialInfoView.frame.origin.y + 125
            self.loginLbl.config(color: TEXT_BLACK_COLOR!, font: highBold, align: .left, text: "login_with_user")
            
        }
    }
    
    
    //go to signup page
    @objc func tapSignup(gesture: UITapGestureRecognizer) {
        let text = "\(Utility.shared.Json().value(forKey: "dont_account_already") as! String) \(Utility.shared.Json().value(forKey: "signup") as! String)"
        let termsRange = (text as NSString).range(of: (Utility.shared.Json().value(forKey: "signup") as! String))
        // comment for now
        if gesture.didTapAttributedTextInLabel(label: self.signupLbl, inRange: termsRange) {
            if LocalDefault().isUser()!{
                let loginObj = SignupPage()
                self.navigationController?.pushViewController(loginObj, animated: true)
            }else{
                let loginObj = TaskerSignup()
                self.navigationController?.pushViewController(loginObj, animated: true)
            }
        }
    }
    
    @IBAction func mobileLoginBtnTapped(_ sender: UIButton) {
        FUIAuth.defaultAuthUI()?.delegate = self
        let phoneProvider = FUIPhoneAuth.init(authUI: FUIAuth.defaultAuthUI()!)
        FUIAuth.defaultAuthUI()?.providers = [phoneProvider]
        let phoneProviderNew = FUIAuth.defaultAuthUI()?.providers.first as! FUIPhoneAuth
        phoneProviderNew.signIn(withPresenting: self, phoneNumber: nil)
    }
    
    @IBAction func switchLoginBtnTapped(_ sender: Any) {
        self.emailTF.text = ""
        self.passwordTF.text = ""
        
        let btnTxt = self.loginSwitchBtn.titleLabel?.text
        let taskerLogin = Utility.shared.Json().value(forKey: "tasker_login") as! String
        
        if btnTxt == taskerLogin{
            LocalDefault().setRole(type: "tasker")
        }else{
            LocalDefault().setRole(type: "user")
        }
        self.checkIsUser()
        self.viewDidLayoutSubviews()
    }
    
    
    
    //login button action
    @IBAction func loginBtnTapped(_ sender: Any) {
        self.view.endEditing(true)
        if self.emailTF.isEmptyValue() {
            Utility.shared.showAlert(msg: "enter_email")
        }else if !(self.emailTF.text?.isValidEmail())!{
            Utility.shared.showAlert(msg: "enter_valid_email")
        }else if self.passwordTF.isEmptyValue() {
            Utility.shared.showAlert(msg: "enter_password")
        }else{
            self.login_type = "email"
            self.login_id = self.emailTF.text!
            self.signInApiService()
        }
        
    }
    
    //MARK: facebook sign in
    @IBAction func fbBtnTapped(_ sender: Any) {
        if Utility.shared.isConnectedToNetwork(){
            if AccessToken.current != nil {
                // User is logged in, do work such as go to next view controller.
                self.getFBUserData()
            }else{
                let login = LoginManager()
                login.logIn(permissions: ["public_profile","email"], from: self, handler: { result, error in
                    
                    if error != nil {
                        print("Process error ")
                    } else if (result?.isCancelled)! {
                        print("Cancelled")
                    } else {
                        self.startLoading()
                        self.getFBUserData()
                    }
                })
            }
        }
    }
    // Get facebook user details based on accesstoken
    func getFBUserData(){
        /*
        if((AccessToken.current) != nil){
            GraphRequest(graphPath: "me", parameters: ["fields": "id,email,name,picture.type(large)"]).start(completionHandler: { (connection, result, error) -> Void in
                if (error == nil){
                    let responseDict = result as! NSDictionary
                    let fb_id = responseDict.value(forKey: "id") as! String
                    self.login_id = fb_id
                    self.login_type = "facebook"
                    self.profile_url = URL.init(string: responseDict.value(forKeyPath: "picture.data.url") as! String)
                    if (responseDict.value(forKey: "email") != nil){
                        let mail = responseDict.value(forKey: "email") as! String
                        self.checkLogin(id: mail,name:(responseDict.value(forKey: "name") as! String))
                    }else{
                        Utility.shared.showAlert(msg: "fb_mail_permission_disabled")
                    }
                }
            })
        }
         */
    }
    
    //MARK: google sign in
    @IBAction func googleBtnTapped(_ sender: Any) {
        let signInConfig = GIDConfiguration.init(clientID: GOOGLE_CLIENT_ID)
//        GIDSignIn.sharedInstance.signIn(with: signInConfig, presenting: self) { user, error in
        GIDSignIn.sharedInstance.signIn(withPresenting: self){ user, error in
            guard error == nil else {
//                Utility.shared.stopAnimation(viewController: self)
                return
            }
            guard let user = user else {
//                Utility.shared.stopAnimation(viewController: self)
                return
            }
            let usera = user.user
            if (usera.profile?.hasImage ?? false) {
                let url = usera.profile?.imageURL(withDimension: 200)
                self.profile_url = url
            }
            let userId = usera.userID
            self.login_id = userId!
            self.login_type = "google"
            self.checkLogin(id: (usera.profile?.email ?? ""),name:(usera.profile?.name ?? ""))
            // If sign in succeeded, display the app's main content View.
        }
    }
    
    //MARK: apple sign in
    @IBAction func appleBtnTapped(_ sender: Any) {
        if #available(iOS 13.0, *) {
            let appleIDProvider = ASAuthorizationAppleIDProvider()
            let request = appleIDProvider.createRequest()
            request.requestedScopes = [.fullName, .email]
            let authorizationController = ASAuthorizationController(authorizationRequests: [request])
            authorizationController.delegate = self
            authorizationController.presentationContextProvider = self
            authorizationController.performRequests()
        }
    }
    @available(iOS 13.0, *)
    /*  func authorizationController(controller: ASAuthorizationController, didCompleteWithAuthorization authorization: ASAuthorization) {
     if let appleIDCredential = authorization.credential as? ASAuthorizationAppleIDCredential {
     login_type = "apple"
     login_id = appleIDCredential.user
     self.startLoading()
     if appleIDCredential.fullName?.familyName != nil{
     let firstName = appleIDCredential.fullName?.givenName
     let secondName = appleIDCredential.fullName?.familyName
     let email = appleIDCredential.email
     self.checkLogin(id: email!, name: "\(firstName!) \(secondName!)")
     }else{
     print("already signin \(appleIDCredential.user)")
     self.checkLogin(id: appleIDCredential.user, name: nil)
     }
     }
     }*/
    func authorizationController(controller: ASAuthorizationController, didCompleteWithAuthorization authorization: ASAuthorization) {
        switch authorization.credential {
        case let appleIDCredential as ASAuthorizationAppleIDCredential:
            
            // Create an account in your system.
            let userIdentifier = appleIDCredential.user
            let fullName = appleIDCredential.fullName
            let email = appleIDCredential.email
            
            // For the purpose of this demo app, store the `userIdentifier` in the keychain.
            login_type = "apple"
            login_id = appleIDCredential.user
            self.startLoading()
            if appleIDCredential.fullName?.familyName != nil{
                let firstName = appleIDCredential.fullName?.givenName
                let secondName = appleIDCredential.fullName?.familyName
                let email = appleIDCredential.email
                self.checkLogin(id: email!, name: "\(firstName!) \(secondName!)")
            }else{
                print("already signin \(appleIDCredential.user)")
                self.checkLogin(id: appleIDCredential.user, name: nil)
            }
            
        case let passwordCredential as ASPasswordCredential:
            print("password signin \(passwordCredential.user)")
            
            // Sign in using an existing iCloud Keychain credential.
            let username = passwordCredential.user
            let password = passwordCredential.password
            
        // For the purpose of this demo app, show the password credential as an alert.
        //            DispatchQueue.main.async {
        //                self.showPasswordCredentialAlert(username: username, password: password)
        //            }
        
        default:
            break
        }
    }
    @available(iOS 13.0, *)
    func authorizationController(controller: ASAuthorizationController, didCompleteWithError error: Error) {
        print("APPLE SIGN IN ERROR \(error.localizedDescription)")
    }
    @available(iOS 13.0, *)
    func presentationAnchor(for controller: ASAuthorizationController) -> ASPresentationAnchor {
        return self.view.window!
    }
    
    //check login api service
    func checkLogin(id:String,name:String?)  {
        self.startLoading()
        let Obj = BaseAPI()
        let requestDict = NSMutableDictionary.init()
        requestDict.setValue(self.login_id, forKey: "login_id")
        requestDict.setValue(self.login_type, forKey: "login_type")
        requestDict.setValue(DEVICE_MODE, forKey: "device_mode")
        requestDict.setValue("iOS", forKey: "device_platform")
        requestDict.setValue(LocalDefault.shared.FCM(), forKey: "device_token")
        requestDict.setValue(Utility.shared.languageCode(), forKey: "language_type")
        
        if self.login_type == "apple" && name == nil{
            requestDict.setValue("", forKey: "email")
            requestDict.setValue("", forKey: "name")
        }else{
            requestDict.setValue(id, forKey: "email")
            requestDict.setValue(name, forKey: "name")
        }
        Obj.baseService(subURl: SOCIAL_SIGNIN_API, params: requestDict as? Parameters, onSuccess: {response in
            self.stopLoading()
            do{
                let jsonDecoder = JSONDecoder()
                let login = try jsonDecoder.decode(LoginModel.self, from: response.data!)
                if login.status_code == 200{
                    LocalDefault.shared.setUser(id: login.user_id!)
                    LocalDefault.shared.setAccess(token: login.access_token!)
                    Utility.shared.updateProfile()
                    if login.new_account == "true"{
                        self.uploadProfileImg()
                    }
                    SocketClass.sharedInstance.connect()
                    if let appDelegate = UIApplication.shared.delegate as? AppDelegate {
                        appDelegate.setInitialViewController()
                    }
                }else if login.status_code == 400{
                    
                    if login.account_exists == "1"{
                        Utility.shared.customToast(msg: login.message!)
                    }else{
                        if name != nil{
                            //                        self.nameTF.text = name
                            //                        self.emailTF.text = id
                            //                        self.nameTF.isUserInteractionEnabled = false
                            //                        self.emailTF.isUserInteractionEnabled = false
                        }else{
                            Utility.shared.showToast(msg: "cannot_fetch_email")
                        }
                    }
                }
            }catch{
            }
        })
    }
    
    //sign in api call
    func signInApiService()  {
        self.startLoading()
        let requestDict = NSMutableDictionary.init()
        requestDict.setValue(self.login_type, forKey: "login_type")
        requestDict.setValue(self.emailTF.text, forKey: "login_id")
        requestDict.setValue(self.emailTF.text, forKey: "email")
        requestDict.setValue(self.passwordTF.text, forKey: "password")
        requestDict.setValue(DEVICE_MODE, forKey: "device_mode")
        requestDict.setValue("iOS", forKey: "device_platform")
        requestDict.setValue(LocalDefault.shared.FCM(), forKey: "device_token")
        var sub_api = String()
        if LocalDefault().isUser()!{
            sub_api = USER_SIGNIN_API
        }else{
            sub_api = TASKER_SIGNIN_API
        }
        apiObj.baseService(subURl: sub_api, params: requestDict as? Parameters, onSuccess: {response in
            self.stopLoading()
            do{
                let jsonDecoder = JSONDecoder()
                let login = try jsonDecoder.decode(LoginModel.self, from: response.data!)
                if login.status_code == 200{
                    LocalDefault.shared.setUser(data: response.data!)
                    LocalDefault.shared.setUser(id: login.user_id!)
                    LocalDefault.shared.setAccess(token: login.access_token!)
                    Utility.shared.updateProfile()
                    SocketClass.sharedInstance.connect()
                    if let appDelegate = UIApplication.shared.delegate as? AppDelegate {
                        appDelegate.setInitialViewController()
                    }
                }else if login.status_code == 400{
                    Utility.shared.serverAlert(msg: login.message!)
                }
            }catch{
            }
        })
    }
    
    //upload social profile image
    func uploadProfileImg() {
        if profile_url != nil{
            DispatchQueue.global().async {
                let data = try? Data(contentsOf: self.profile_url!) //make sure your image in this url does exist, otherwise unwrap in a if let check / try-catch
                let image = UIImage(data: data!)
                let imageData: Data = image!.jpegData(compressionQuality: 0.5)!
                let imageSize: Int = imageData.count
                let size = Double(imageSize) / 1000.0
                print("image size \(size)")
                let api = BaseAPI()
                api.upload(sub_url: USER_PICTURE_UPLOAD, image: imageData, type: "image", onSuccess: {response in
                })
            }
        }
    }
    
    //MARK: textfield delegate
    
    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        textField.resignFirstResponder()
        
        return true
    }
    func textField(_ textField: UITextField, shouldChangeCharactersIn range: NSRange, replacementString string: String) -> Bool {
        let msg = textField.text! + string
        if textField.tag == 1{
            if string == " "{
                return false
            }
        }
        
        if msg.containsEmoji(){
            return false
        }else{
            return true
        }
    }
    
    @IBAction func forgotBtnTapped(_ sender: Any) {
        let forgotObj = ForgotPage()
        forgotObj.modalPresentationStyle = .fullScreen
        self.navigationController?.present(forgotObj, animated: true, completion: nil)
    }
    
    
}
extension LoginPage: FUIAuthDelegate {
    //phone number delegate
    func authUI(_ authUI: FUIAuth, didSignInWith authDataResult: AuthDataResult?, error: Error?) {
        if authDataResult?.user != nil{
            let requestDict = NSMutableDictionary.init()
            requestDict.setValue((authDataResult?.user.phoneNumber ?? ""), forKey: "mobile")
            requestDict.setValue(DEVICE_MODE, forKey: "device_mode")
            requestDict.setValue("iOS", forKey: "device_platform")
            requestDict.setValue(LocalDefault.shared.FCM(), forKey: "device_token")
            requestDict.setValue(Utility.shared.languageCode(), forKey: "language_type")
            var sub_api = String()
            if LocalDefault().isUser()!{
                requestDict.setValue("user", forKey: "type")
                sub_api = MOBILE_LOGIN_URL
            }else{
                requestDict.setValue("tasker", forKey: "type")
                sub_api = TASKER_MOBILE_LOGIN_URL
            }
            apiObj.baseService(subURl: sub_api, params: requestDict as? Parameters, onSuccess: {response in
                self.stopLoading()
                do{
                    let jsonDecoder = JSONDecoder()
                    let login = try jsonDecoder.decode(LoginModel.self, from: response.data!)
                    if login.status_code == 200{
                        if LocalDefault().isUser()! && (login.type ?? "") == "user"{
                            LocalDefault.shared.setUser(data: response.data!)
                            LocalDefault.shared.setUser(id: login.user_id!)
                            LocalDefault.shared.setAccess(token: login.access_token!)
                            Utility.shared.updateProfile()
                            SocketClass.sharedInstance.connect()
                            if let appDelegate = UIApplication.shared.delegate as? AppDelegate {
                                appDelegate.setInitialViewController()
                            }
                        }else if !LocalDefault().isUser()! && (login.type ?? "") == "tasker"{
                            LocalDefault.shared.setUser(data: response.data!)
                            LocalDefault.shared.setUser(id: login.user_id!)
                            LocalDefault.shared.setAccess(token: login.access_token!)
                            Utility.shared.updateProfile()
                            SocketClass.sharedInstance.connect()
                            if let appDelegate = UIApplication.shared.delegate as? AppDelegate {
                                appDelegate.setInitialViewController()
                            }
                        }
                        else {
                            var message = (Utility.shared.Json().value(forKey: "account not exist") as! String)
                            if LocalDefault().isUser()! && (login.type ?? "") != "user" {
                                message = (Utility.shared.Json().value(forKey: "Phone number exist with another tasker") as! String)
                            }
                            else if !LocalDefault().isUser()! && (login.type ?? "") != "tasker" {
                                message = (Utility.shared.Json().value(forKey: "Phone number exist with another user") as! String)
                            }
                            let alert = UIAlertController(title: (Utility.shared.Json().value(forKey: "alert") as! String), message: message, preferredStyle: UIAlertController.Style.alert)
                            alert.addAction(UIAlertAction(title: (Utility.shared.Json().value(forKey: "ok") as! String), style: UIAlertAction.Style.cancel, handler: { action in
                            }))
                            self.present(alert, animated: true, completion: nil)
                        }
                        
                    }else if login.status_code == 400{
                        let alert = UIAlertController(title: (Utility.shared.Json().value(forKey: "alert") as! String), message: login.message!, preferredStyle: UIAlertController.Style.alert)
                        alert.addAction(UIAlertAction(title: (Utility.shared.Json().value(forKey: "ok") as! String), style: UIAlertAction.Style.cancel, handler: { action in
                            if login.account_exists ?? "" == "0" {
                                if LocalDefault().isUser()!{
                                    let loginObj = SignupPage()
                                    loginObj.mobileNumber = (authDataResult?.user.phoneNumber ?? "")
                                    self.navigationController?.pushViewController(loginObj, animated: true)
                                }else{
                                    let loginObj = TaskerSignup()
                                    loginObj.mobileNumber = (authDataResult?.user.phoneNumber ?? "")
                                    self.navigationController?.pushViewController(loginObj, animated: true)
                                }
                            }
                        }))
                        self.present(alert, animated: true, completion: nil)
                        //                    UIApplication.shared.keyWindow?.rootViewController?.present(alert, animated: true, completion: nil)
                    }
                }catch let error {
                    print("Error: \(error.localizedDescription)")
                }
            })
        }
    }
    
    func authUI(_ authUI: FUIAuth, didFinish operation: FUIAccountSettingsOperationType, error: Error?) {
    }
    func authUI(_ authUI: FUIAuth, didSignInWith authDataResult: AuthDataResult?, url: URL?, error: Error?) {
    }
}
