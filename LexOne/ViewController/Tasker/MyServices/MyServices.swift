//
//  MyServices.swift
//  LexOne
//
//  Created by Roby on 07/10/20.
//  Copyright © 2020 Hitasoft. All rights reserved.
//

import UIKit

class MyServices: UIViewController,UITableViewDelegate,UITableViewDataSource {
    
    @IBOutlet var titleLbl: UILabel!
    @IBOutlet var navigationView: UIView!
    @IBOutlet var serviceTableView: UITableView!
    
    var services:[MyWorks]?
    var viewType = String()
    var parent_cat_id = String()
    var parent_cat_name = String()
    var parent_cat_type = String()
    
    override func viewDidLoad() {
        super.viewDidLoad()
        self.initalSetup()
    }
    override var preferredStatusBarStyle: UIStatusBarStyle {
        return .lightContent
    }
    override func viewDidLayoutSubviews() {
        self.navigationView.bottomRadius()
        self.checkRTL()
    }
    override func viewWillAppear(_ animated: Bool) {
        self.updateTheme()
    }
    //check rtl layout
      func checkRTL()  {
          if Utility.shared.isRTL(){
              self.view.transform = CGAffineTransform(scaleX: -1, y: 1)
              self.titleLbl.transform = CGAffineTransform(scaleX: -1, y: 1)
          }
      }
    //initial setup
    func initalSetup()  {
        self.addLoader()
        self.navigationView.backgroundColor = PRIMARY_COLOR
        self.titleLbl.config(color: TEXT_WHITE_COLOR!, font: headBold, align: .center, text: "")
        self.titleLbl.text = parent_cat_name
        serviceTableView.register(UINib(nibName: "MyServicesCell", bundle: nil), forCellReuseIdentifier: "MyServicesCell")
        self.startLoading()
        self.getServices()
        self.addPullDownRefresh()
    }
    
    func addPullDownRefresh() {
        let animator = DefaultRefreshAnimator(frame: CGRect(x: 0, y: 0, width: 24, height: 24))
        self.serviceTableView.fty.pullToRefresh.add(animator: animator) { [unowned self] in
            self.getServices()
        }
    }
    @IBAction func backBtnTapped(_ sender: Any) {
        self.navigationController?.popViewController(animated: true)
    }
    
    //get my services list
    func getServices(){
        if Utility.shared.isConnectedToNetwork(){
            let Obj = BaseAPI()
            let request = NSMutableDictionary()
            request.setValue(LocalDefault.shared.userID(), forKey: "user_id")
            request.setValue(self.parent_cat_id, forKey: "parent_category_id")
            
            Obj.baseService(subURl: MY_SERVICES_API, params: request as? Parameters, onSuccess: {response in
                do{
                    let jsonDecoder = JSONDecoder()
                    let model = try jsonDecoder.decode(MyServicesModel.self, from: response.data!)
                    if model.status_code == 200{
                        self.serviceTableView.delegate = self
                        self.serviceTableView.dataSource = self
                        self.services = model.services!
                        self.serviceTableView.reloadData()
                        self.serviceTableView.fty.pullToRefresh.end()
                    }else if model.status_code == 400{
                    }
                    self.stopLoading()
                }catch{
                }
            })
        }
    }
    
    
    //MARK: tableview delegate
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return services!.count
    }
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "MyServicesCell", for: indexPath) as! MyServicesCell
        let model = services![indexPath.row]
        let item_img = URL.init(string: model.service_image!)
        cell.serviceImgView.sd_setImage(with: item_img, placeholderImage: #imageLiteral(resourceName: "service_placeholder"))
        cell.serviceNameLbl.text = model.service_name
        cell.subCategoryNameLbl.text = model.subcategory_name
        let defaultDict = LocalDefault.shared.appDefaults()
        if model.service_status == "0" {
            cell.inActiveView.isHidden = false
        }else{
            cell.inActiveView.isHidden = true
        }
        cell.priceLbl.text = "\(defaultDict?.value(forKey: "currency_symbol") as! String) \(model.service_price!)/\(model.service_pricing!)"
        cell.priceLbl.adjustsFontSizeToFitWidth = true

        return cell
    }
    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        return 80
    }
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        let model = services![indexPath.row]
        if model.service_status == "0" {
            Utility.shared.showToast(msg: "service_disabled")
        }else{
            let detailObj = ServiceDetails()
              if services?.count == 1{
                  detailObj.isLast = true
              }
              detailObj.works = model
              detailObj.parent_cat_id = self.parent_cat_id
              detailObj.parent_cat_type = self.parent_cat_type
              detailObj.refreshRequest = {
                  self.getServices()
              }
              self.navigationController?.pushViewController(detailObj, animated: true)
        }
        
    }
    
}
