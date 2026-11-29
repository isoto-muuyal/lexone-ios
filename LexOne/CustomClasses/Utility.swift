//
//  Utility.swift
//  LexOne
//
//  Originally created by Roby on 27/08/20.
//  Rebranded to LexOne — Copyright © 2024 LexOne. All rights reserved.
//

import UIKit
import SystemConfiguration
import AwaitToast

class Utility: NSObject {
    
    static let shared = Utility()
    
    //MARK:set App language
    /// Localized string from the language JSON, or `fallback` if the key is missing
    /// (avoids the `as! String` crash for keys not yet added to every language file).
    func localized(_ key: String, fallback: String) -> String {
        return (self.Json().value(forKey: key) as? String) ?? fallback
    }
    /// Server messages from the legacy API can still say "Tasker". Users must only
    /// ever see "lawyer"/"abogado", so every server text shown in an alert or toast
    /// passes through here.
    func lawyerWording(_ text: String) -> String {
        let code = languageCode()
        let singular: String
        let plural: String
        switch code {
        case "es": (singular, plural) = ("abogado", "abogados")
        case "fr": (singular, plural) = ("avocat", "avocats")
        case "ar": (singular, plural) = ("محامٍ", "محامون")
        default: (singular, plural) = ("lawyer", "lawyers")
        }
        var result = text
        let rules: [(String, String)] = [
            ("\\b[Tt]askers\\b", plural),
            ("\\b[Tt]askeurs?\\b", singular),
            ("\\b[Tt]asker\\b", singular),
            ("تاسكرز", plural),
            ("تاسكر", singular),
        ]
        for (pattern, replacement) in rules {
            result = result.replacingOccurrences(of: pattern, with: replacement, options: .regularExpression)
        }
        return result
    }
    func Json() -> NSDictionary {
        return UserDefaults.standard.value(forKey: "language_json") as! NSDictionary
    }
    func setApp(language: String){
        if let path = Bundle.main.path(forResource:language, ofType: "json") {
            do {
                let data = try Data(contentsOf: URL(fileURLWithPath: path), options: .mappedIfSafe)
                let jsonResult = try JSONSerialization.jsonObject(with: data, options: .mutableLeaves)
                UserDefaults.standard.set(jsonResult as! NSDictionary, forKey: "language_json")
            } catch {
                // handle error
            }
        }
        UserDefaults.standard.set(language, forKey: "language")
    }
    func language() -> String? {
        return UserDefaults.standard.value(forKey: "language") as? String
    }
    func isRTL() -> Bool {
        if language() == "عربى"{
            return  true
        }
        return false
    }

    //update own user profile
    func updateProfile()  {
        let Obj = BaseAPI()
        let requestDict = NSMutableDictionary.init()
        requestDict.setValue(LocalDefault.shared.userID(), forKey: "user_id")
        var subURL = String()
        if LocalDefault().isUser()!{
            subURL = USER_PROFILE_API
        }else{
            subURL = TASKER_PROFILE_API
        }
        Obj.baseService(subURl: subURL, params: requestDict as? Parameters, onSuccess: {response in
            LocalDefault.shared.setUser(data: response.data!)
        })
    }
    //update own user profile
    func updateDeviceToken()  {
        let Obj = BaseAPI()
        let requestDict = NSMutableDictionary.init()
        requestDict.setValue(LocalDefault.shared.userID(), forKey: "user_id")
        requestDict.setValue(LocalDefault.shared.FCM(), forKey: "device_token")
        var subURL = String()
        if LocalDefault().isUser()!{
            subURL = USER_PROFILE_API
        }else{
            subURL = TASKER_PROFILE_API
        }
        Obj.baseService(subURl: subURL, params: requestDict as? Parameters, onSuccess: {response in
            LocalDefault.shared.setUser(data: response.data!)
        })
    }
    
    func networkAlert()  {
        if !self.isConnectedToNetwork(){
            let msg = Utility.shared.Json().value(forKey: "network_error") as! String

            let alert = UIAlertController(title: (Utility.shared.Json().value(forKey: "alert") as! String), message: msg, preferredStyle: UIAlertController.Style.alert)
            alert.addAction(UIAlertAction(title: (Utility.shared.Json().value(forKey: "ok") as! String), style: UIAlertAction.Style.cancel, handler: { action in
                UIApplication.shared.open(URL(string: UIApplication.openSettingsURLString)!, options: [:], completionHandler: nil)
            }))
            UIApplication.shared.connectedScenes
                .compactMap { $0 as? UIWindowScene }
                .flatMap { $0.windows }
                .first(where: \.isKeyWindow)?
                .rootViewController?
                .present(alert, animated: true, completion: nil)
        }
    }
    //MARK: Network rechability
    func isConnectedToNetwork() -> Bool {
        var zeroAddress = sockaddr_in(sin_len: 0, sin_family: 0, sin_port: 0, sin_addr: in_addr(s_addr: 0), sin_zero: (0, 0, 0, 0, 0, 0, 0, 0))
        zeroAddress.sin_len = UInt8(MemoryLayout.size(ofValue: zeroAddress))
        zeroAddress.sin_family = sa_family_t(AF_INET)
        
        let defaultRouteReachability = withUnsafePointer(to: &zeroAddress) {
            $0.withMemoryRebound(to: sockaddr.self, capacity: 1) {zeroSockAddress in
                SCNetworkReachabilityCreateWithAddress(nil, zeroSockAddress)
            }
        }
        var flags: SCNetworkReachabilityFlags = SCNetworkReachabilityFlags(rawValue: 0)
        if SCNetworkReachabilityGetFlags(defaultRouteReachability!, &flags) == false {
            return false
        }
        
        // Working for Cellular and WIFI
        let isReachable = (flags.rawValue & UInt32(kSCNetworkFlagsReachable)) != 0
        let needsConnection = (flags.rawValue & UInt32(kSCNetworkFlagsConnectionRequired)) != 0
        let ret = (isReachable && !needsConnection)
        return ret
        
    }
    //random id generation
    func messageID() -> String  {
        let timestamp = NSDate().timeIntervalSince1970
        return "\(LocalDefault.shared.userID()!)\(timestamp)"
    }
    //local time to UTC time
    func toUTC(local: Date) -> String? {
        let dateFormatter = DateFormatter()
        dateFormatter.calendar = Calendar.current
        dateFormatter.timeZone = TimeZone(abbreviation: "UTC")
        dateFormatter.dateFormat = "yyyy-MM-dd'T'HH:mm:ss.SSS'Z'"
        return dateFormatter.string(from: local)
    }
    //getUTC time
    func UTC() -> String? {
        let date = Date()
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd'T'HH:mm:ss.SSS'Z'"
        formatter.timeZone = TimeZone(abbreviation: "UTC")
        let utcTimeZoneStr = formatter.string(from: date)
        return utcTimeZoneStr
    }
    //utc to local date
    func toLocal(dateStr: String,format:String) -> String? {
        let date = Date(timeIntervalSince1970: getTimeFromUTC(dateStr))
        let dateFormat = DateFormatter()
        dateFormat.timeZone = TimeZone.current //Set timezone that you want
        dateFormat.dateFormat = format
        return dateFormat.string(from: date)
    }
    
    func getTimeFromUTC(_ date: String) -> Double {
        let dateFormat = DateFormatter()
        dateFormat.dateFormat = "yyyy-MM-dd'T'HH:mm:ss.SSS'Z'"
        dateFormat.timeZone = TimeZone(abbreviation: "UTC")
        dateFormat.locale = Locale(identifier: "en_US_POSIX")
        var dateD = Date()
        if let dateC = dateFormat.date(from: date) {
            dateD = dateC
        }
        return dateD.timeIntervalSince1970
    }
    
    //get status
    func get(status:String) -> String {
        if status == "requested"{
            return (Utility.shared.Json().value(forKey: "requested") as? String)!
        }else  if status == "accepted"{
            return (Utility.shared.Json().value(forKey: "accepted") as? String)!
        }else if status == "paid"{
            return (Utility.shared.Json().value(forKey: "paid") as? String)!
        }else if status == "started"{
            return (Utility.shared.Json().value(forKey: "started") as? String)!
        }else if status == "completed"{
            return (Utility.shared.Json().value(forKey: "completed") as? String)!
        }else if status == "cancelled"{
            return (Utility.shared.Json().value(forKey: "cancelled") as? String)!
        }else if status == "refunded"{
            if LocalDefault.shared.isUser()!{
                return (Utility.shared.Json().value(forKey: "refunded") as? String)!
            }else{
                return (Utility.shared.Json().value(forKey: "cancelled") as? String)!
            }
        }else if status == "expired"{
            return (Utility.shared.Json().value(forKey: "expired") as? String)!
        }else if status == "active"{
            return (Utility.shared.Json().value(forKey: "active") as? String)!
        }else if status == "pending"{
            return (Utility.shared.Json().value(forKey: "pending") as? String)!
        }
        return status
    }
    //get status
    func color(status:String) -> UIColor {
        if status == "requested" || status == "paid" || status == "started" || status == "pending" {
            if status == "requested" {
                if LocalDefault.shared.isUser()!{
                    return .red
                }
            }
            return #colorLiteral(red: 0.2392156869, green: 0.6745098233, blue: 0.9686274529, alpha: 1)
        }else  if status == "accepted" || status == "completed" || status == "active"{
            if status == "accepted" {
                if LocalDefault.shared.isUser()!{
                    return .red
                }
            }
            return RATING_GREEN!
        }else if status == "cancelled"  || status == "refunded" || status == "expired"{
            return .red
        }
        return .lightGray
    }
    
    //utc to local date
    func lastSeen(dateStr:String)->String {
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "yyyy-MM-dd'T'HH:mm:ss.SSS'Z'"
        let date = dateFormatter.date(from: dateStr)// create   date from string
        
        dateFormatter.timeZone = TimeZone.current //Set timezone that you want
        dateFormatter.locale = NSLocale.current
//        dateFormatter.timeZone = TimeZone(abbreviation: "EET")!
//        dateFormatter.locale = Locale(identifier: "en_US_POSIX")
        dateFormatter.dateFormat = "hh.mm a"
        let calendar = NSCalendar.current
        if calendar.isDateInToday(date!) {
            return "Today, \(toLocal(dateStr: dateStr, format: "hh.mm a")!)"
        }else if calendar.isDateInYesterday(date!){
            return "Yesterday, \(toLocal(dateStr: dateStr, format: "hh.mm a")!)"
        }else{
            return toLocal(dateStr: dateStr, format: "hh.mm a")!
        }
    }
    
    
    //utc to local date
    func msg(Time:String)->String {
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "yyyy-MM-dd'T'HH:mm:ss.SSS'Z'"
        let date = dateFormatter.date(from: Time)// create   date from string
        dateFormatter.timeZone = TimeZone.current //Set timezone that you want
        dateFormatter.locale = NSLocale.current
        dateFormatter.dateFormat = "hh.mm a"
        let calendar = NSCalendar.current
        if calendar.isDateInToday(date!) {
            return toLocal(dateStr: Time, format: "hh.mm a")!
        }else{
            return toLocal(dateStr: Time, format: "hh.mm a")!
            
        }
    }
    
    func showAlert(msg:String) {
        // create the alert
        let alert = UIAlertController(title: (Utility.shared.Json().value(forKey: "alert") as! String), message: (Utility.shared.Json().value(forKey: msg) as! String), preferredStyle: UIAlertController.Style.alert)
        alert.addAction(UIAlertAction(title: (Utility.shared.Json().value(forKey: "ok") as! String), style: UIAlertAction.Style.cancel, handler: { action in
            
        }))
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap { $0.windows }
            .first(where: \.isKeyWindow)?
            .rootViewController?
            .present(alert, animated: true, completion: nil)
    }
    func languageCode() -> String {
        let languageStr = Utility().language()
        var language_code = String()
        if languageStr == "عربى"{
            language_code = "ar"
        }else if languageStr == "Française"{
            language_code = "fr"
        }else if languageStr == "English"{
            language_code = "en"
        }else if languageStr == "Spanish" {
            language_code = "es"
            }
        return language_code
    }
    
    func serverAlert(msg:String) {
        // create the alert
        let alert = UIAlertController(title: (Utility.shared.Json().value(forKey: "alert") as! String), message: lawyerWording(msg), preferredStyle: UIAlertController.Style.alert)
        alert.addAction(UIAlertAction(title: (Utility.shared.Json().value(forKey: "ok") as! String), style: UIAlertAction.Style.cancel, handler: { action in
        }))
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap { $0.windows }
            .first(where: \.isKeyWindow)?
            .rootViewController?
            .present(alert, animated: true, completion: nil)
    }
    
    func showToast(msg:String)  {
        let defaultAppearance = ToastAppearanceManager.default
        defaultAppearance.height = 60
        defaultAppearance.backgroundColor = .black
        defaultAppearance.numberOfLines = 2
        defaultAppearance.textAlignment = .left
        defaultAppearance.textFont = subReg!
        defaultAppearance.textColor = .white
        let toast: Toast = Toast.default(text: Utility.shared.Json().value(forKey: msg) as! String)
        toast.show()
    }
    
    func customToast(msg:String)  {
        let defaultAppearance = ToastAppearanceManager.default
        defaultAppearance.height = 60
        defaultAppearance.backgroundColor = .black
        defaultAppearance.numberOfLines = 2
        defaultAppearance.textAlignment = .left
        defaultAppearance.textFont = subReg!
        defaultAppearance.textColor = .white
        let toast: Toast = Toast.default(text: lawyerWording(msg))
        toast.show()
    }
    //check app update
    func checkAppUpdate()  {
        let appDefault = LocalDefault.shared.appDefaults()
        let status = appDefault?.value(forKeyPath: "app_update.status") as! String
        if status == "true"{
            let store_version = appDefault?.value(forKeyPath: "app_update.ios_version") as! NSString
            let appVersion = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? NSString
            let invite_link = URL(string: appDefault?.value(forKey: "invite_link") as? String ?? "")
            if appVersion!.floatValue < store_version.floatValue{
                let forceUpdate = appDefault?.value(forKeyPath: "app_update.ios_force_update") as! NSString
                let alert = UIAlertController(title: Utility.shared.Json().value(forKey: "alert") as? String, message: Utility.shared.Json().value(forKey: "app_update_info") as? String, preferredStyle: UIAlertController.Style.alert)
                if forceUpdate == "false"{
                    alert.addAction(UIAlertAction(title: Utility.shared.Json().value(forKey: "cancel") as? String, style: UIAlertAction.Style.default, handler: nil))
                }
                alert.addAction(UIAlertAction(title:Utility.shared.Json().value(forKey: "ok") as? String , style: .default, handler: { action in
                    if let url = invite_link, UIApplication.shared.canOpenURL(url) {
                        UIApplication.shared.open(url)
                    }
                }))
                UIApplication.shared.connectedScenes
                    .compactMap { $0 as? UIWindowScene }
                    .flatMap { $0.windows }
                    .first(where: \.isKeyWindow)?
                    .rootViewController?
                    .present(alert, animated: true, completion: nil)
            }
        }
    }
    
    //get theme
    func getTheme()-> String{
        if #available(iOS 13.0, *) {
            if UITraitCollection.current.userInterfaceStyle == .dark{
                return "dark"
            }else{
                return "light"
            }
        } else {
            return "dark"
        }
    }
    //get formatted json from array
    func json(from object:Any) -> String? {
        guard let data = try? JSONSerialization.data(withJSONObject: object, options: []) else {
            return nil
        }
        return String(data: data, encoding: String.Encoding.utf8)
    }
    
    //MARK: Check string is empty
    func checkEmpty(str:String) -> Bool {
        if  (str == "") || (str == "NULL") || (str == "(null)") || (str == "<null>") || (str == "Json Error") || (str.isEmpty) ||  str.trimmingCharacters(in: .whitespaces).isEmpty || str.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines).isEmpty  {
            return true
        }
        return false
    }
    
    func translate(msg: String, callback:@escaping (_ translatedText:String) -> ()) {
        var request = URLRequest(url: URL(string: "https://translation.googleapis.com/language/translate/v2?key=\(GOOGLE_API_KEY)")!)
        request.httpMethod = "POST"
        request.addValue("application/json", forHTTPHeaderField: "Content-Type")
        request.addValue(Bundle.main.bundleIdentifier ?? "", forHTTPHeaderField: "X-Ios-Bundle-Identifier")
        
        let targetLanguage = LocalDefault.shared.translation()
        let jsonRequest = [
            "q": msg,
            "target": targetLanguage as Any,
        ] as [String : Any]
        
        if let jsonData = try? JSONSerialization.data(withJSONObject: jsonRequest, options: .prettyPrinted) {
            request.httpBody = jsonData
            let task: URLSessionDataTask = URLSession.shared.dataTask(with: request) { (data, response, error) in
                guard error == nil else {
                    print("Something went wrong: \(String(describing: error?.localizedDescription))")
                    return
                }
                
                if let httpResponse = response as? HTTPURLResponse {
                    if let data = data {
                        print("Response [\(httpResponse.statusCode)] - \(data)")
                    }
                    do {
                        if let data = data {
                            if let json = try JSONSerialization.jsonObject(with: data, options:JSONSerialization.ReadingOptions.mutableContainers) as? NSDictionary {
                                if let jsonData = json["data"] as? [String : Any] {
                                    if let translations = jsonData["translations"] as? [NSDictionary] {
                                        if let translation = translations.first as? [String : Any] {
                                            if let translatedText = translation["translatedText"] as? String {
                                                callback(translatedText)
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    } catch {
                        print("Serialization failed: \(error.localizedDescription)")
                    }
                }
            }
            
            task.resume()
        }
    }
}
