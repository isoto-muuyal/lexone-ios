//
//  BaseAPI.swift
//  LexOne
//
//  Created by Roby on 28/08/20.
//  Copyright © 2020 Hitasoft. All rights reserved.
//

import UIKit
import Alamofire
import Foundation
import SwiftyJSON
import CoreLocation

public typealias Parameters = [String: Any]

class BaseAPI: NSObject {

    //POST METHOD
    public func baseService(subURl: String, params: Parameters!, onSuccess success: @escaping (AFDataResponse<Any>) -> Void) {
        let BaseUrl = URL(string: API_BASE_URL+subURl)
//        print("API URL : \(c+subURl)")
        print("PARAMETER : \(params!)")
        if Utility.shared.isConnectedToNetwork(){
            var header:HTTPHeaders? =  nil
            if(LocalDefault.shared.accessToken() != nil) {
                header = self.getHeaders()
                print("ACCESS TOKEN : \(LocalDefault.shared.accessToken()!)")
            }
            
            AF.sessionConfiguration.timeoutIntervalForRequest = 15
            AF.sessionConfiguration.requestCachePolicy = .reloadIgnoringCacheData
            //webservice call
            AF.request(BaseUrl!, method:.post, parameters: params!, headers: header).responseJSON { response in
                //sucesss block
                switch response.result {
                case .success:
                    do {
                        let jsonResponse = try JSON.init(data: response.data!)
                        print("RESPONSE : \(jsonResponse)")
                        let success_code = jsonResponse["status_code"].int
                        let message = jsonResponse["message"].stringValue
                        
                        if success_code == 401{
                           // LocalDefault.shared.logOut()
                            LocalDefault.shared.deactivateAccount()
                            self.alert(message: "account_deactivated")
                        }else if success_code == 402{
                            LocalDefault.shared.deleteAccount()
                            self.alert(message: "account_deleted")
                        }
                    } catch {
                        print("JSONSerialization error:", error)
                        
                    }
                    success(response)
                    break
                case .failure(let error):
                    print("FAILURE RESPONSE: \(error.localizedDescription)")
                    print("FAILURE CODE: \(error._code)")
                    
                    loaderView.isHidden = true
                    if error._code == NSURLErrorTimedOut{
                        Utility.shared.showToast(msg: "something_went_wrong")
                    }else if error._code == NSURLErrorNotConnectedToInternet{
                    }else if error._code == NSURLErrorNetworkConnectionLost{
                        self.baseService(subURl: subURl, params: params, onSuccess:{response in
                        })
                    }else{
                    }
                }
            }
        }
    }
    
    // GET METHOD — legacy (responseJSON, used by old screens)
    public func getDetails(subURl: String,onSuccess success: @escaping (AFDataResponse<Any>) -> Void) {
        let BaseUrl = URL(string: API_BASE_URL+subURl)
        print("API URL : \(API_BASE_URL+subURl)")
        
        if Utility().isConnectedToNetwork(){
            var header:HTTPHeaders? =  nil
            if(LocalDefault.shared.accessToken() != nil) {
                header = self.getHeaders()
                print("ACCESS TOKEN : \(LocalDefault.shared.accessToken()!)")
            }
            AF.sessionConfiguration.timeoutIntervalForRequest = 15
            AF.sessionConfiguration.requestCachePolicy = .reloadIgnoringCacheData
            //webservice call
            AF.request(BaseUrl!, method:.get, parameters: nil, headers: header).responseJSON { response in
                //sucesss block
                switch response.result {
                case .success:
                    do {
                        let jsonResponse = try JSON.init(data: response.data!)
                        print("RESPONSE : \(jsonResponse)")
                        let success_code = jsonResponse["status_code"].int
                        if success_code == 401{
                           // LocalDefault.shared.logOut()
                            LocalDefault.shared.deactivateAccount()
                            self.alert(message: "account_deactivated")
                        }else if success_code == 402{
                            LocalDefault.shared.deleteAccount()
                            self.alert(message: "account_deleted")
                        }
                    } catch {
                        print("JSONSerialization error:", error)
                    }
                    
                    success(response)
                    break
                case .failure(let error):
                    print("FAILURE RESPONSE: \(error.localizedDescription)")
                    loaderView.isHidden = true
                    if error._code == NSURLErrorNetworkConnectionLost{
                        self.getDetails(subURl: subURl, onSuccess:{response in
                        })
                    }
                }
            }
        }
    }

    // GET METHOD — raw data variant.
    // Use this instead of getDetails() whenever you need JSONDecoder to parse
    // the response (CalendarPage, CasesListPage, ClientsListPage, etc.).
    // .responseData preserves the original bytes so JSONDecoder receives
    // valid UTF-8 JSON — unlike .responseJSON which consumes/transforms them
    // and causes NSCocoaErrorDomain 3840 "Unexpected end of file" crashes.
    public func getRawData(subURl: String,
                           onSuccess success: @escaping (Data?) -> Void,
                           onFailure failure: ((Error) -> Void)? = nil) {
        guard let baseUrl = URL(string: API_BASE_URL + subURl) else {
            failure?(NSError(domain: "LexAPI", code: -1,
                             userInfo: [NSLocalizedDescriptionKey: "Invalid URL"]))
            return
        }
        print("API URL (raw): \(API_BASE_URL + subURl)")

        guard Utility().isConnectedToNetwork() else { return }

        var header: HTTPHeaders? = nil
        if let token = LocalDefault.shared.accessToken() {
            header = self.getHeaders()
            print("ACCESS TOKEN : \(token)")
        }

        AF.sessionConfiguration.timeoutIntervalForRequest = 15
        AF.sessionConfiguration.requestCachePolicy = .reloadIgnoringCacheData

        AF.request(baseUrl, method: .get, parameters: nil, headers: header)
            .responseData { response in
                switch response.result {
                case .success(let data):
                    print("RAW RESPONSE (\(subURl)): \(String(data: data, encoding: .utf8) ?? "<binary>")")
                    // Check for auth revocation in raw bytes too
                    if let sc = (try? JSONSerialization.jsonObject(with: data) as? [String: Any])?["status_code"] as? Int {
                        if sc == 401 { self.alert(message: "account_deactivated"); return }
                        if sc == 402 { self.alert(message: "account_deleted");     return }
                    }
                    success(data)
                case .failure(let error):
                    print("RAW FAILURE (\(subURl)): \(error.localizedDescription)")
                    loaderView.isHidden = true
                    failure?(error)
                    if error._code == NSURLErrorNetworkConnectionLost {
                        self.getRawData(subURl: subURl, onSuccess: success, onFailure: failure)
                    }
                }
            }
    }

    // POST METHOD — raw data variant (same reasoning as getRawData above).
    public func postRawData(subURl: String,
                            params: Parameters,
                            onSuccess success: @escaping (Data?) -> Void,
                            onFailure failure: ((Error) -> Void)? = nil) {
        guard let baseUrl = URL(string: API_BASE_URL + subURl) else {
            failure?(NSError(domain: "LexAPI", code: -1,
                             userInfo: [NSLocalizedDescriptionKey: "Invalid URL"]))
            return
        }
        print("API URL (post-raw): \(API_BASE_URL + subURl)")
        print("PARAMS: \(params)")

        guard Utility().isConnectedToNetwork() else { return }

        var header: HTTPHeaders? = nil
        if let token = LocalDefault.shared.accessToken() {
            header = self.getHeaders()
            print("ACCESS TOKEN : \(token)")
        }

        AF.sessionConfiguration.timeoutIntervalForRequest = 15
        AF.sessionConfiguration.requestCachePolicy = .reloadIgnoringCacheData

        AF.request(baseUrl, method: .post, parameters: params, headers: header)
            .responseData { response in
                switch response.result {
                case .success(let data):
                    print("RAW POST RESPONSE (\(subURl)): \(String(data: data, encoding: .utf8) ?? "<binary>")")
                    if let sc = (try? JSONSerialization.jsonObject(with: data) as? [String: Any])?["status_code"] as? Int {
                        if sc == 401 { self.alert(message: "account_deactivated"); return }
                        if sc == 402 { self.alert(message: "account_deleted");     return }
                    }
                    success(data)
                case .failure(let error):
                    print("RAW POST FAILURE (\(subURl)): \(error.localizedDescription)")
                    loaderView.isHidden = true
                    failure?(error)
                }
            }
    }
    
    
    //MARK: UPLOAD IMAGE
    public func upload(sub_url:String,image:Data,type:String, onSuccess success: @escaping (AFDataResponse<Data?>) -> Void) {
        
        if Utility.shared.isConnectedToNetwork(){
            let BaseUrl = URL(string: UPLOAD_BASE_URL+sub_url)
            print("API URL : \(UPLOAD_BASE_URL+sub_url)")
            let parameters = ["user_id": "\(LocalDefault.shared.userID() ?? "")"]
            print("PARAMS : \(parameters)")
            
            var header:HTTPHeaders? =  nil
            if(LocalDefault.shared.accessToken() != nil) {
                header = self.getHeaders()
                print("ACCESS TOKEN : \(LocalDefault.shared.accessToken()!)")
            }
            AF.sessionConfiguration.timeoutIntervalForRequest = 15
            AF.sessionConfiguration.requestCachePolicy = .reloadIgnoringCacheData
            AF.upload(multipartFormData: { (multipartFormData) in
                multipartFormData.append(image, withName: type, fileName: "profile.jpeg", mimeType: "image/jpeg")
                for (key, value) in parameters {
                    multipartFormData.append((value.data(using: String.Encoding(rawValue: String.Encoding.utf8.rawValue))!), withName: key)
                }
            },to: BaseUrl!, usingThreshold: UInt64.init(),
              method: .post,
              headers: header).response{ response in
                switch response.result {
                case .success:
                    do {
                        let jsonResponse = try JSON.init(data: response.data!)
                        print("RESPONSE : \(jsonResponse)")
                        let success_code = jsonResponse["status_code"].int
                        if success_code == 401{
                           // LocalDefault.shared.logOut()
                            LocalDefault.shared.deactivateAccount()
                            self.alert(message: "account_deactivated")
                        }else if success_code == 402{
                            LocalDefault.shared.deleteAccount()
                            self.alert(message: "account_deleted")
                        }
                    } catch {
                        print("JSONSerialization error:", error)
                    }
                    success(response)
                    break
                case .failure(let error):
                    print("FAILURE RESPONSE: \(error.localizedDescription)")
                    loaderView.isHidden = true
                }
            }
        }
    }
    //MARK: UPLOAD audio
    public func uploadAudio(audioData:Data, onSuccess success: @escaping (AFDataResponse<Data?>) -> Void) {
        
        if Utility.shared.isConnectedToNetwork(){
            var subURL = String()
            if LocalDefault().isUser()!{
                subURL = USER_AUDIO_UPLOAD_API
            }else{
                subURL = TASKER_AUDIO_UPLOAD_API
                
            }
            let BaseUrl = URL(string: UPLOAD_BASE_URL+subURL)
            print("API URL : \(UPLOAD_BASE_URL+subURL)")
            let parameters = ["user_id": "\(LocalDefault.shared.userID() ?? "")"]
            print("PARAMS : \(parameters)")
           
            var header:HTTPHeaders? =  nil
            if(LocalDefault.shared.accessToken() != nil) {
                header = self.getHeaders()
                print("ACCESS TOKEN : \(LocalDefault.shared.accessToken()!)")
            }
            AF.sessionConfiguration.timeoutIntervalForRequest = 15
            AF.sessionConfiguration.requestCachePolicy = .reloadIgnoringCacheData
            AF.upload(multipartFormData: { (multipartFormData) in
                multipartFormData.append(audioData, withName: "audio", fileName: "audio.wav", mimeType: "audio/wav")
                for (key, value) in parameters {
                    multipartFormData.append((value.data(using: String.Encoding(rawValue: String.Encoding.utf8.rawValue))!), withName: key)
                }
            },to: BaseUrl!, usingThreshold: UInt64.init(),
              method: .post,
              headers: header).response{ response in
                switch response.result {
                case .success:
                    do {
                        let jsonResponse = try JSON.init(data: response.data!)
                        print("RESPONSE : \(jsonResponse)")
                        let success_code = jsonResponse["status_code"].int
                        if success_code == 401{
                           // LocalDefault.shared.logOut()
                            LocalDefault.shared.deactivateAccount()
                            self.alert(message: "account_deactivated")
                        }else if success_code == 402{
                            LocalDefault.shared.deleteAccount()
                            self.alert(message: "account_deleted")
                        }
                    } catch {
                        print("JSONSerialization error:", error)
                    }
                    success(response)
                    break
                case .failure(let error):
                    print("FAILURE RESPONSE: \(error.localizedDescription)")
                    loaderView.isHidden = true
                }
            }
        }
    }
    public func uploadFile(image:Data,fileType:String,name:String,type:String, onSuccess success: @escaping (AFDataResponse<Any>) -> Void , onProgress progress: @escaping (_ value: Progress?) -> Void) {
        let BaseUrl = URL(string: UPLOAD_BASE_URL+MEDIA_UPLOAD_API)
        print("API URL : \(UPLOAD_BASE_URL+TASKER_PICTURE_UPLOAD)")
        let parameters = ["user_id": "\(LocalDefault.shared.userID() ?? "")","type": "\(type)","name": "\(name)"]
        print("PARAMS : \(parameters)")
        var request = URLRequest(url:BaseUrl!)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type");
        if(LocalDefault.shared.accessToken() != nil) {
            request.setValue(LocalDefault.shared.accessToken()! as String, forHTTPHeaderField: "Authorization")
            print("ACCESS TOKEN : \(LocalDefault.shared.accessToken()!)")
        }
        print("type : \(fileType)")
        
        var mime_type = String()
        if fileType == ".jpg" {
            mime_type = "image/jpeg"
        }else if fileType == ".png"{
            mime_type = "image/png"
        }else if fileType == ".pdf"{
            mime_type = "application/pdf"
        }
        AF.sessionConfiguration.timeoutIntervalForRequest = 15
        AF.sessionConfiguration.requestCachePolicy = .reloadIgnoringCacheData
        AF.upload(multipartFormData: { multiPart in
            multiPart.append(image, withName: "image", fileName: name, mimeType: mime_type)
            for (key, value) in parameters {
                multiPart.append((value.data(using: String.Encoding(rawValue: String.Encoding.utf8.rawValue))!), withName: key)
            }
        }, with: request)
            .uploadProgress(queue: .main, closure: { progressValue in
                //Current upload progress of file
                print("Upload Progress: \(progressValue.fractionCompleted)")
                progress(progressValue)
                
            })
            .responseJSON(completionHandler: { response in
                //Do what ever you want to do with response
                print("RESPONSE : \(response)")
                
                do {
                    let jsonResponse = try JSON.init(data: response.data!)
                    print("RESPONSE : \(jsonResponse)")
                    let success_code = jsonResponse["status_code"].int
                    if success_code == 401{
                       // LocalDefault.shared.logOut()
                        LocalDefault.shared.deactivateAccount()
                        self.alert(message: "account_deactivated")
                    }else if success_code == 402{
                        LocalDefault.shared.deleteAccount()
                        self.alert(message: "account_deleted")
                    }
                    success(response)
                } catch {
                    print("JSONSerialization error:", error)
                }
                
            })
    }
    
    
    //MARK: http headers
    func getHeaders() -> HTTPHeaders {
       
        let headers: HTTPHeaders = [
            "Authorization": LocalDefault.shared.accessToken()! as String,
            "Content-Type": "application/x-www-form-urlencoded",
            "Accept-Language":Utility.shared.languageCode()
        ]
//        print("language code \(Utility.shared.languageCode())")
        return headers
    }
    
    /// GET against the web API (WEB_API_BASE_URL). Unlike getDetails, a 401
    /// here does NOT deactivate/log out the user: these endpoints back optional
    /// widgets, so callers just get a failure and can hide the widget.
    public func getWebDetails(subURl: String, query: [String: String] = [:], onComplete: @escaping (Result<Data, Error>) -> Void) {
        guard var components = URLComponents(string: WEB_API_BASE_URL + subURl) else {
            onComplete(.failure(URLError(.badURL)))
            return
        }
        if !query.isEmpty {
            components.queryItems = query.map { URLQueryItem(name: $0.key, value: $0.value) }
        }
        guard let url = components.url else {
            onComplete(.failure(URLError(.badURL)))
            return
        }
        AF.request(url, method: .get, headers: self.webHeaders())
            .validate(statusCode: 200..<300)
            .responseData { response in
                self.completeWeb(url: url, response: response, onComplete: onComplete)
            }
    }

    /// JSON POST against the web API. Same auth/401 behaviour as getWebDetails.
    /// `timeout` is per request (the LLM agent endpoint can take 15-30s).
    public func postWebJSON(subURl: String, body: [String: Any], timeout: TimeInterval = 60, onComplete: @escaping (Result<Data, Error>) -> Void) {
        self.sendWebJSON(method: .post, subURl: subURl, body: body, timeout: timeout, onComplete: onComplete)
    }

    /// JSON PUT against the web API (availability, appointment updates).
    public func putWebJSON(subURl: String, body: [String: Any], timeout: TimeInterval = 60, onComplete: @escaping (Result<Data, Error>) -> Void) {
        self.sendWebJSON(method: .put, subURl: subURl, body: body, timeout: timeout, onComplete: onComplete)
    }

    /// DELETE against the web API (no body). Same auth/401 behaviour as getWebDetails.
    public func deleteWebJSON(subURl: String, timeout: TimeInterval = 60, onComplete: @escaping (Result<Data, Error>) -> Void) {
        guard let url = URL(string: WEB_API_BASE_URL + subURl) else {
            onComplete(.failure(URLError(.badURL)))
            return
        }
        AF.request(url, method: .delete, headers: self.webHeaders(), requestModifier: { $0.timeoutInterval = timeout })
            .validate(statusCode: 200..<300)
            .responseData { response in
                self.completeWeb(url: url, response: response, onComplete: onComplete)
            }
    }

    /// Multipart upload (one file in the "file" field, plus optional text `fields`) against the web API.
    public func uploadWebFile(subURl: String, data: Data, fileName: String, mimeType: String, fields: [String: String] = [:], timeout: TimeInterval = 120, onComplete: @escaping (Result<Data, Error>) -> Void) {
        guard let url = URL(string: WEB_API_BASE_URL + subURl) else {
            onComplete(.failure(URLError(.badURL)))
            return
        }
        AF.upload(multipartFormData: { form in
            for (key, value) in fields { form.append(Data(value.utf8), withName: key) }
            form.append(data, withName: "file", fileName: fileName, mimeType: mimeType)
        }, to: url, method: .post, headers: self.webHeaders(), requestModifier: { $0.timeoutInterval = timeout })
            .validate(statusCode: 200..<300)
            .responseData { response in
                self.completeWeb(url: url, response: response, onComplete: onComplete)
            }
    }

    private func sendWebJSON(method: HTTPMethod, subURl: String, body: [String: Any], timeout: TimeInterval, onComplete: @escaping (Result<Data, Error>) -> Void) {
        guard let url = URL(string: WEB_API_BASE_URL + subURl) else {
            onComplete(.failure(URLError(.badURL)))
            return
        }
        AF.request(url, method: method, parameters: body, encoding: JSONEncoding.default, headers: self.webHeaders(),
                   requestModifier: { $0.timeoutInterval = timeout })
            .validate(statusCode: 200..<300)
            .responseData { response in
                self.completeWeb(url: url, response: response, onComplete: onComplete)
            }
    }

    private func webHeaders() -> HTTPHeaders {
        var headers: HTTPHeaders = ["Accept-Language": Utility.shared.languageCode()]
        if let token = LocalDefault.shared.accessToken() {
            headers.add(name: "Authorization", value: token)
        }
        return headers
    }

    private func completeWeb(url: URL, response: AFDataResponse<Data>, onComplete: (Result<Data, Error>) -> Void) {
        switch response.result {
        case .success(let data):
            onComplete(.success(data))
        case .failure(let error):
            print("WEB API ERROR \(url): \(error.localizedDescription)")
            onComplete(.failure(error))
        }
    }

    public func getLocation(destinationCoordination:CLLocationCoordinate2D,pickupCoordination:CLLocationCoordinate2D,  onSuccess success: @escaping (AFDataResponse<Any>) -> Void , onProgress progress: @escaping (_ value: Progress?) -> Void) {
        
        let GetBaseUrl = URL(string: "https://maps.googleapis.com/maps/api/directions/json?origin=\(pickupCoordination.latitude),\(pickupCoordination.longitude)&destination=\(destinationCoordination.latitude),\(destinationCoordination.longitude)&sensor=false&key=\(GOOGLE_API_KEY)&mode=driving")!
        print("BASE URL : \(String(describing: GetBaseUrl))")
        if Utility().isConnectedToNetwork(){
            //webservice call
            AF.request(GetBaseUrl, method:.get, parameters: nil, encoding: URLEncoding.httpBody, headers: nil).responseJSON { response in
                //sucesss block
                switch response.result {
                case .success:
                    do {
                        let jsonResponse = try JSON.init(data: response.data!)
                        print("RESPONSE : \(jsonResponse)")
                     
                    } catch {
                        print("JSONSerialization error:", error)
                    }
                    success(response)
                    break
                case .failure(let error):
                    print("FAILURE RESPONSE: \(error.localizedDescription)")
                    print("FAILURE CODE: \(error._code)")
                    
                    loaderView.isHidden = true
                    if error._code == NSURLErrorTimedOut{
                        Utility.shared.showToast(msg: "something_went_wrong")
                    }
                }
            }
        }
    }
    
    //get distance from pickup and drop
    public func getDistance(pickup:CLLocationCoordinate2D,drop:CLLocationCoordinate2D,  onSuccess success: @escaping (AFDataResponse<Any>) -> Void , onProgress progress: @escaping (_ value: Progress?) -> Void) {
        let GetBaseUrl = URL(string: "https://maps.googleapis.com/maps/api/distancematrix/json?origins=\(pickup.latitude),\(pickup.longitude)&destinations=\(drop.latitude),\(drop.longitude)&sensor=false&key=\(GOOGLE_API_KEY)&mode=driving")!
        print("BASE URL : \(String(describing: GetBaseUrl))")
        if Utility().isConnectedToNetwork(){
            //webservice call
            AF.request(GetBaseUrl, method:.get, parameters: nil, encoding: URLEncoding.httpBody, headers: nil).responseJSON { response in
                //sucesss block
                switch response.result {
                case .success:
                    do {
                        let jsonResponse = try JSON.init(data: response.data!)
                        print("RESPONSE : \(jsonResponse)")
                     
                    } catch {
                        print("JSONSerialization error:", error)
                    }
                    success(response)
                    break
                case .failure(let error):
                    print("FAILURE RESPONSE: \(error.localizedDescription)")
                    print("FAILURE CODE: \(error._code)")
                    
                    loaderView.isHidden = true
                    if error._code == NSURLErrorTimedOut{
                        Utility.shared.showToast(msg: "something_went_wrong")
                    }
                }
            }
        }
    }
    
    
    func alert(message: String){
        let msg = Utility.shared.Json().value(forKey: message) as! String
        let alert = UIAlertController(title: (Utility.shared.Json().value(forKey: "alert") as! String), message: msg, preferredStyle: UIAlertController.Style.alert)
        alert.addAction(UIAlertAction(title: (Utility.shared.Json().value(forKey: "ok") as! String), style: UIAlertAction.Style.cancel, handler: { action in
            if let myDelegate = UIApplication.shared.delegate as? AppDelegate {
                myDelegate.setInitialViewController()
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

