//
//  PortfolioPage.swift
//  LexOne
//
//  Created by Roby on 29/09/20.
//  Copyright © 2020 Hitasoft. All rights reserved.
//

import UIKit

class PortfolioPage: UIViewController,UICollectionViewDataSource,UICollectionViewDelegateFlowLayout,UINavigationControllerDelegate, UIImagePickerControllerDelegate{
    
    @IBOutlet var titleLbl: UILabel!
    @IBOutlet var navigationView: UIView!
    @IBOutlet var portfolioCollectionView: UICollectionView!
    @IBOutlet var uploadView: UIView!
    @IBOutlet var nextBtn: UIButton!
    
    let portfolioArray = NSMutableArray()
    let apiObj =  BaseAPI()
    var currentUploadIndex = -1
    var viewType = String()
    var isProgressing = false
    var uploadLimit = 0
    var picker = UIImagePickerController()
    
    override func viewDidLoad() {
        super.viewDidLoad()
        self.initalSetup()
    }
    override var preferredStatusBarStyle: UIStatusBarStyle {
        return .lightContent
    }
    override func viewDidLayoutSubviews() {
        self.navigationView.bottomRadius()
        self.uploadView.addDottedLine()
        self.nextBtn.topRadius()
    }
    override func viewWillAppear(_ animated: Bool) {
        self.updateTheme()
    }
    //check rtl
    func checkRTL()  {
        if Utility.shared.isRTL(){
            self.view.transform = CGAffineTransform(scaleX: -1, y: 1)
            self.titleLbl.transform = CGAffineTransform(scaleX: -1, y: 1)
        }
    }
    @IBAction func backBtnTapped(_ sender: Any) {
        self.navigationController?.popViewController(animated: true)
    }
    
    //initial setup
    func initalSetup()  {
        self.addLoader()
        self.portfolioCollectionView.reloadData()
        self.navigationView.backgroundColor = PRIMARY_COLOR
        portfolioCollectionView.register(UINib(nibName: "PortfolioCell", bundle: nil), forCellWithReuseIdentifier: "PortfolioCell")
        self.portfolioCollectionView.contentInset = UIEdgeInsets.init(top: 15, left: 20, bottom: 80, right: 20)
        
        self.titleLbl.config(color: TEXT_WHITE_COLOR!, font: headBold, align: .center, text: "my_portfolio")
        self.nextBtn.config(color: TEXT_WHITE_COLOR!, font: headBold, align: .center, title: "next")
        self.nextBtn.backgroundColor = PRIMARY_COLOR
        
        if viewType == "profile"{
            self.nextBtn.isHidden = true
        }
        
        let defalutDict = LocalDefault.shared.appDefaults()
        let limit = defalutDict?.value(forKey: "tasker_portfolio_limit") as! NSString
        uploadLimit = Int(limit.intValue)
        let tap = UITapGestureRecognizer(target: self, action: #selector(self.chooseImage(_:)))
        self.uploadView.addGestureRecognizer(tap)
        self.addPullDownRefresh()
        self.getPortfolioList()
        self.checkRTL()
        self.startLoading()
        
    }
    //add pull down
     func addPullDownRefresh() {
         let animator = DefaultRefreshAnimator(frame: CGRect(x: 0, y: 0, width: 24, height: 24))
         self.portfolioCollectionView.fty.pullToRefresh.add(animator: animator) { [unowned self] in
             self.getPortfolioList()
         }
     }
    
    @IBAction func nextBtnTapped(_ sender: Any) {
        
        if self.portfolioArray.count != 0{
            if let appDelegate = UIApplication.shared.delegate as? AppDelegate {
                LocalDefault.shared.setHint(status: "true")
                appDelegate.setInitialViewController()
            }
        }else{
            Utility.shared.showToast(msg: "add_atleast_one")
        }
        
    }
    
    //get portfolio list
    func getPortfolioList(){
        if Utility.shared.isConnectedToNetwork(){
            let request = NSMutableDictionary()
            request.setValue(LocalDefault.shared.userID(), forKey: "user_id")
            request.setValue("portfolio", forKey: "type")
            apiObj.baseService(subURl: GET_MEDIA_API, params: request as? Parameters, onSuccess: {response in
                let responseDict = response.value as! NSDictionary
                let status_code = responseDict.value(forKey: "status_code") as! Int
                if status_code == 200{
                    self.portfolioArray.removeAllObjects()
                    self.portfolioArray.addObjects(from: responseDict.value(forKey: "items")  as! [Any])
                    self.portfolioCollectionView.delegate = self
                    self.portfolioCollectionView.dataSource = self
                    self.portfolioCollectionView.reloadData()
                }else{
                    self.portfolioArray.removeAllObjects()
                }
                self.stopLoading()
                self.portfolioCollectionView.fty.pullToRefresh.end()

            })
        }
    }
    //remove alert
    @objc func removeAlert(sender:UIButton){
        let alertObj = AlertPage()
        alertObj.modalPresentationStyle = .overCurrentContext
        alertObj.viewType = "delete"
        alertObj.deleteRequest = {
            self.removeMedia(index: sender.tag)
        }
        self.navigationController?.present(alertObj, animated: false, completion: nil)
    }
    //remove file
    func removeMedia(index:Int)  {
        if Utility.shared.isConnectedToNetwork(){
            let fileDict = self.portfolioArray.object(at: index) as! NSDictionary
            let item_id = fileDict.value(forKey: "item_id") as! String
            let request = NSMutableDictionary()
            request.setValue(LocalDefault.shared.userID(), forKey: "user_id")
            request.setValue(item_id, forKey: "media_id")
            apiObj.baseService(subURl: DELETE_MEDIA_API, params: request as? Parameters, onSuccess: {response in
                let responseDict = response.value as! NSDictionary
                let status_code = responseDict.value(forKey: "status_code") as! Int
                if status_code == 200{
                    self.portfolioArray.removeObject(at: index)
                    self.portfolioCollectionView.reloadData()
                }
            })
        }
    }
    
    
    //collection view delegate
    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        return self.portfolioArray.count
    }
    
    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let cell : PortfolioCell = collectionView.dequeueReusableCell(withReuseIdentifier: "PortfolioCell", for: indexPath) as! PortfolioCell
        let portfolioDict = self.portfolioArray.object(at: indexPath.row) as! NSDictionary
        cell.tag =  indexPath.row + 5000
        let index = indexPath.row + 5000
        
        let userimgURL = URL.init(string: portfolioDict.value(forKey: "item_url") as! String)
        cell.portfolioImgView.sd_setImage(with: userimgURL, placeholderImage: #imageLiteral(resourceName: "service_placeholder"))
        cell.portfolioImgView.backgroundColor = LINE_COLOR
        if index !=  currentUploadIndex{
        }else{
        }
        cell.deleteBtn.tag = indexPath.row
        cell.deleteBtn.addTarget(self, action: #selector(self.removeAlert(sender:)), for: .touchUpInside)
        
        return cell
    }
    
    func collectionView(_ collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout, sizeForItemAt indexPath: IndexPath) -> CGSize {
        var collectionViewSize = CGFloat()
        collectionViewSize = (portfolioCollectionView.frame.size.width)-60
        
        return CGSize(width: (collectionViewSize/2), height:(collectionViewSize/2)-30)
    }
    func collectionView(_ collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout, minimumInteritemSpacingForSectionAt section: Int) -> CGFloat {
        return 0.0
    }
    
    func collectionView(_ collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout, minimumLineSpacingForSectionAt section: Int) -> CGFloat {
        return 20.0
    }
    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        let portfolioDict = self.portfolioArray.object(at: indexPath.row) as! NSDictionary
        let imgView = ImageViewer()
        imgView.modalPresentationStyle = .fullScreen
        imgView.viewType = "portfolio"
        imgView.selectedDict = portfolioDict
        imgView.selectedIndex = indexPath.row
        imgView.imageListArray = self.portfolioArray
        self.navigationController?.present(imgView, animated: true, completion: nil)
    }
    
    //choose file to upload
    @objc func chooseImage(_ sender: UITapGestureRecognizer? = nil) {
        if uploadLimit > self.portfolioArray.count {
            if isProgressing {
                Utility.shared.showToast(msg: "portfolio_in_progress")
            }else{
                // handling code
                self.uploadMenu()
            }
        }else{
            Utility.shared.customToast(msg: "\(Utility.shared.Json().value(forKey:"upload_limit") as! String) \(uploadLimit)")
        }
    }
    
    
    func uploadMenu() {
        let action = UIAlertController(title: nil, message: nil, preferredStyle: .actionSheet)
        
        // Create and add the Cancel action
        let cancelAction = UIAlertAction(title: (Utility.shared.Json().value(forKey: "cancel") as! String), style: .cancel) { action -> Void in
            // Just dismiss the action sheet
        }
        action.addAction(cancelAction)
        
        // Create and add first option action
        let camera = UIAlertAction(title: (Utility.shared.Json().value(forKey: "camera") as! String), style: .default) { action -> Void in
            self.picker.delegate = self
            self.picker.sourceType = .camera
            self.picker.allowsEditing = false
            self.picker.modalPresentationStyle = .fullScreen
            self.present(self.picker, animated: true, completion: nil)
        }
        action.addAction(camera)
        
        // Create and add a second option action
        let gallery = UIAlertAction(title: (Utility.shared.Json().value(forKey: "gallery") as! String), style: .default) { action -> Void in
            self.picker.delegate = self
            self.picker.sourceType = .photoLibrary
            self.picker.allowsEditing = false
            self.picker.modalPresentationStyle = .fullScreen
            self.present(self.picker, animated: true, completion: nil)
        }
        action.addAction(gallery)
        // Present the AlertController
        self.present(action, animated: true, completion: nil)
    }
    
    //image picker delegate
    func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey : Any]) {
        self.picker.dismiss(animated: true, completion: nil)
        guard let image = info[.originalImage] as? UIImage else {
            Utility.shared.showAlert(msg: "image_not_valid")
            return
        }
        let imageData = image.jpegData(compressionQuality: 0.5)
        let imageSize: Int = imageData!.count
        let size = Double(imageSize) / 1000.0
        if size <= 2000{
            self.startLoading()
            let tempDict = NSMutableDictionary()
            tempDict.setValue("image", forKey: "item_name")
            tempDict.setValue("", forKey: "item_id")
            tempDict.setValue("", forKey: "item_url")
            self.currentUploadIndex = 5000 + self.portfolioArray.count
            self.portfolioArray.add(tempDict)
            self.portfolioCollectionView.reloadData()
            
            print("current indexxx \(self.currentUploadIndex)")
            let cell = self.view.viewWithTag(self.currentUploadIndex) as? PortfolioCell
            
            isProgressing = true
            apiObj.uploadFile(image: imageData!, fileType: "jpeg", name: "image", type: "portfolio", onSuccess: {response in
                let dict = response.value as! NSDictionary
                let status_code =  dict.value(forKey: "status_code") as! Int
                if status_code == 200{
                    self.currentUploadIndex = -1
                    self.isProgressing = false
                    self.getPortfolioList()
                    Utility.shared.showToast(msg: "added_successfully")
                    
                }
                self.stopLoading()
            }, onProgress: { prog in
                print("check progress here \(prog?.fractionCompleted)")
            }
            )
        }else{
            Utility.shared.showAlert(msg: "maximum_limit")
        }
    }
    
    
}

