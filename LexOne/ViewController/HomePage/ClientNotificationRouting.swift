//
//  ClientNotificationRouting.swift
//  LexOne
//
//  Push-notification redirection for clients, shared by the client home screens
//  (HomePage and the chat home, AgentChatPage in home mode).
//

import UIKit

extension UIViewController {
    /// Opens the screen a tapped push notification points to (client side).
    func routePendingClientNotification() {
        if LocalDefault.shared.notifcationType() != nil{
            if LocalDefault.shared.notifcationType() == "chat"{
                let Obj = BaseAPI()
                let request = NSMutableDictionary()
                request.setValue(LocalDefault.shared.userID(), forKey: "user_id")
                request.setValue(LocalDefault.shared.notificationID(), forKey: "chat_id")
                Obj.baseService(subURl: USER_CHAT_INFO, params: request as? Parameters, onSuccess: {response in
                    let responseDict = response.value as! NSDictionary
                    let status_code = responseDict.value(forKey: "status_code") as! Int
                    if status_code == 200{
                        let detailObj = MessageDetails()
                        detailObj.chatDict =  responseDict
                        detailObj.receiverID =  responseDict.value(forKey: "user_id") as! String
                        detailObj.chatID =  responseDict.value(forKey: "chat_id") as! String
                        detailObj.viewType = "chat"
                        detailObj.bookingID =  responseDict.value(forKey: "booking_id") as! String
                        detailObj.refreshChat = {
                        }
                        self.navigationController?.pushViewController(detailObj, animated: true)
                        LocalDefault.shared.clearNotification()
                    }
                })
            }
            else if LocalDefault.shared.notifcationType() == "text"{
                let detailObj = NotificationPage()
                self.navigationController?.pushViewController(detailObj, animated: true)
                LocalDefault.shared.clearNotification()
            }
            else if LocalDefault.shared.notifcationType() == "admin"{
                let detailObj = MessageDetails()
                detailObj.chatType = "admin"
                detailObj.viewType = "chat"
                detailObj.refreshChat = {
                }
                self.navigationController?.pushViewController(detailObj, animated: true)
                LocalDefault.shared.clearNotification()
                
            }else if LocalDefault.shared.notifcationType() == "booking"{
                DispatchQueue.main.async {
                    let detailObj = BookingDetails()
                    detailObj.bookingID = LocalDefault.shared.notificationID()!
                    detailObj.refreshRequest = {
                    }
                    self.navigationController?.pushViewController(detailObj, animated: true)
                    LocalDefault.shared.clearNotification()
                }
               
                
            }
        }
    }

}
