//
//  TabBarClass.swift
//  LexOne
//
//  Created by Roby on 03/09/20.
//  Copyright © 2020 Hitasoft. All rights reserved.
//

import UIKit

class TabBarClass: UITabBarController,UITabBarControllerDelegate {
    
    
    override func viewDidLoad() {
        super.viewDidLoad()
        self.initialSetup()
    }
    override func viewWillAppear(_ animated: Bool) {
        self.navigationController?.setNavigationBarHidden(true, animated: false)

        self.tabBar.backgroundColor = BACKGROUND_COLOR

        if #available(iOS 13.0, *) {
            if LocalDefault.shared.theme() == Utility.shared.Json().value(forKey: "dark") as? NSString{
                overrideUserInterfaceStyle = .dark
            }else if LocalDefault.shared.theme() == Utility.shared.Json().value(forKey: "light") as? NSString{
                overrideUserInterfaceStyle = .light
            }
        }
        
    }
    //initial set up
    func initialSetup()  {
        var edgeInset = UIEdgeInsets()
        if #available(iOS 13, *) {
            // iOS 13:
            let appearance = tabBar.standardAppearance
            appearance.configureWithOpaqueBackground()
            appearance.shadowImage = nil
            appearance.shadowColor = LINE_COLOR
            appearance.stackedLayoutAppearance.selected.iconColor = NAV_SELECTED_COLOR
            appearance.inlineLayoutAppearance.selected.iconColor = NAV_SELECTED_COLOR
            appearance.compactInlineLayoutAppearance.selected.iconColor = NAV_SELECTED_COLOR
            tabBar.standardAppearance = appearance
            edgeInset = UIEdgeInsets.init(top: 10, left: 0, bottom: -5, right: 0)
        }

        // Selected tab icons render as templates tinted legal blue (was baked-in green PNGs).
        self.tabBar.tintColor = NAV_SELECTED_COLOR

        self.tabBarController?.navigationController?.navigationBar.isHidden = true
        self.navigationController?.setNavigationBarHidden(true, animated: false)
        self.delegate = self
        // Do any additional setup after loading the view.
        
        // USER PAGE
        let homeObj = HomePage()
        homeObj.tabBarItem = UITabBarItem.init(title: nil, image: #imageLiteral(resourceName: "tab_home").withRenderingMode(.alwaysOriginal), selectedImage: #imageLiteral(resourceName: "tab_home_sel").withRenderingMode(.alwaysTemplate))
        homeObj.tabBarItem.imageInsets = edgeInset
        
        // TASKER PAGE
        let dashboardObj = TaskerDashboard()
        dashboardObj.tabBarItem = UITabBarItem.init(title: nil, image: #imageLiteral(resourceName: "tab_home").withRenderingMode(.alwaysOriginal), selectedImage: #imageLiteral(resourceName: "tab_home_sel").withRenderingMode(.alwaysTemplate))
        dashboardObj.tabBarItem.imageInsets = edgeInset
        
        let browseObj = BrowseTaskPage()
        browseObj.tabBarItem = UITabBarItem.init(title: nil, image: #imageLiteral(resourceName: "tab_browse").withRenderingMode(.alwaysOriginal), selectedImage: #imageLiteral(resourceName: "tab_browse_sel").withRenderingMode(.alwaysTemplate))
        browseObj.tabBarItem.imageInsets = edgeInset
        
        let msgObj = MessagePage()
        msgObj.tabBarItem = UITabBarItem.init(title: nil, image: #imageLiteral(resourceName: "tab_msg").withRenderingMode(.alwaysOriginal), selectedImage: #imageLiteral(resourceName: "tab_msg_sel").withRenderingMode(.alwaysTemplate))
        msgObj.tabBarItem.imageInsets = edgeInset
        
        let profileObj = ProfilePage()
        profileObj.tabBarItem = UITabBarItem.init(title: nil, image: #imageLiteral(resourceName: "tab_profile").withRenderingMode(.alwaysOriginal), selectedImage: #imageLiteral(resourceName: "tab_profile_sel").withRenderingMode(.alwaysTemplate))
        profileObj.tabBarItem.imageInsets = edgeInset

        if LocalDefault().isUser()!{
            // Client tabs: 1) AI lawyer chat as home (admin banners on top), 2) "Mis documentos",
            // 3) messages, 4) profile. The old category home (HomePage) is no longer a tab.
            let chatHome = AgentChatPage()
            chatHome.isHomeTab = true
            chatHome.tabBarItem = homeObj.tabBarItem
            let documentsObj = ClientDocumentsPage()
            documentsObj.isTabRoot = true
            let docsIcon = UIImage(systemName: "doc.text")
            documentsObj.tabBarItem = UITabBarItem(title: nil, image: docsIcon?.withTintColor(TEXT_LITE_COLOR ?? .gray, renderingMode: .alwaysOriginal),
                                                   selectedImage: UIImage(systemName: "doc.text.fill")?.withRenderingMode(.alwaysTemplate))
            documentsObj.tabBarItem.imageInsets = edgeInset
            self.viewControllers = [chatHome,documentsObj,msgObj,profileObj]
        }else{
            self.viewControllers = [dashboardObj,browseObj,msgObj,profileObj]
        }
        if Utility.shared.isRTL(){
//            self.view.transform = CGAffineTransform(scaleX: -1, y: 1)
//            self.tabBar.subviews[0].transform = CGAffineTransform(scaleX: -1, y: 1)
//            self.tabBar.subviews[1].transform = CGAffineTransform(scaleX: -1, y: 1)
//            self.tabBar.subviews[2].transform = CGAffineTransform(scaleX: -1, y: 1)
//            self.tabBar.subviews[3].transform = CGAffineTransform(scaleX: -1, y: 1)
        }
    }
    
    //tab bar
    func tabBarController(_ tabBarController: UITabBarController, didSelect viewController: UIViewController) {
        if !LocalDefault().isUser()!{
            do{
                let jsonDecoder = JSONDecoder()
                let profile = try jsonDecoder.decode(ProfileModel.self, from: LocalDefault.shared.userInfo()!)
                // Pending payout details are not a blocker; only admin approval is.
                if profile.profile_verified == "false"{
                    Utility.shared.showToast(msg: "waiting_for_admin_approval")
                    if tabBarController.selectedIndex == 1 {
                        tabBarController.selectedIndex = 0
                    }
                }
            }catch{
                
            }
        }
    }
}
