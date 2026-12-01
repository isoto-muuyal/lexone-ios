//
//  TaskerDetails.swift
//  LexOne
//
//  Created by Roby on 21/09/20.
//  Copyright © 2020 Hitasoft. All rights reserved.
//

import UIKit
import MaterialComponents

class TaskerDetails: UIViewController,UITableViewDelegate,UITableViewDataSource {
    
    @IBOutlet var navigationView: UIView!
    @IBOutlet var titleLbl: UILabel!
    @IBOutlet var taskImgLbl: UILabel!
    @IBOutlet var imgScrollView: UIScrollView!
    @IBOutlet var reviewLbl: UILabel!
    @IBOutlet var viewAllBtn: UIButton!
    @IBOutlet var reviewTableView: UITableView!
    @IBOutlet var userImgView: UIImageView!
    @IBOutlet var scrollView: UIScrollView!
    @IBOutlet var bottomView: UIView!
    @IBOutlet var nameLbl: UILabel!
    @IBOutlet var ratingCountLbl: UILabel!
    @IBOutlet var aboutLbl: UILabel!
    @IBOutlet var completedJobsLbl: UILabel!
    @IBOutlet var desLbl: UILabel!
    @IBOutlet var hireBtn: UIButton!
    @IBOutlet var reviewView: UIView!
    
    @IBOutlet var phoneBtn: UIButton!
    var tasker_id = String()
    var userDict = NSDictionary()
    var priceStr = String()
    var reviewsArray = NSMutableArray()
    var taskImages = NSMutableArray()
    var user:Technicians?
    var hireTasker: (() -> Void)?
    var viewType = String()
    var isHire = false
    private let availabilityBtn = UIButton(type: .system)
    private let consultBtn = UIButton(type: .system)
    
    override func viewDidLoad() {
        super.viewDidLoad()
        self.initialSetup()
        // Do any additional setup after loading the view.
    }
    override var preferredStatusBarStyle: UIStatusBarStyle {
        return .lightContent
    }
    override func viewWillAppear(_ animated: Bool) {
        self.updateTheme()
    }
    override func viewDidLayoutSubviews() {
        self.navigationView.bottomRadius()
        self.hireBtn.topRadius()
        self.scrollView.contentSize = CGSize.init(width: FULL_WIDTH, height: self.bottomView.frame.origin.y+self.bottomView.frame.size.height)
        
        
    }
    //check rtl layout
    func checkRTL()  {
        if Utility.shared.isRTL(){
            self.view.transform = CGAffineTransform(scaleX: -1, y: 1)
            self.titleLbl.transform = CGAffineTransform(scaleX: -1, y: 1)
            self.userImgView.transform = CGAffineTransform(scaleX: -1, y: 1)
            self.nameLbl.transform = CGAffineTransform(scaleX: -1, y: 1)
            self.taskImgLbl.transform = CGAffineTransform(scaleX: -1, y: 1)
            self.reviewLbl.transform = CGAffineTransform(scaleX: -1, y: 1)
            self.viewAllBtn.transform = CGAffineTransform(scaleX: -1, y: 1)
            self.ratingCountLbl.transform = CGAffineTransform(scaleX: -1, y: 1)
            self.aboutLbl.transform = CGAffineTransform(scaleX: -1, y: 1)
            self.completedJobsLbl.transform = CGAffineTransform(scaleX: -1, y: 1)
            self.desLbl.transform = CGAffineTransform(scaleX: -1, y: 1)
            self.hireBtn.transform = CGAffineTransform(scaleX: -1, y: 1)
            self.phoneBtn.transform = CGAffineTransform(scaleX: -1, y: 1)
            self.nameLbl.textAlignment = .right
            self.reviewLbl.textAlignment = .right
            self.ratingCountLbl.textAlignment = .right
            self.aboutLbl.textAlignment = .right
            self.completedJobsLbl.textAlignment = .right
            self.desLbl.textAlignment = .right
            self.desLbl.frame.origin.x = 20
            self.phoneBtn.contentHorizontalAlignment = .right
            self.taskImgLbl.textAlignment = .right
            self.viewAllBtn.contentHorizontalAlignment = .left

        }
    }
    // initial design set up
    func initialSetup() {
        self.navigationView.backgroundColor = PRIMARY_COLOR
        self.titleLbl.config(color: TEXT_WHITE_COLOR!, font: headBold, align: .center, text: "profile")
        self.taskImgLbl.config(color: TEXT_BLACK_COLOR!, font: subBold, align: .left, text: "task_images")
        self.reviewLbl.config(color: TEXT_BLACK_COLOR!, font: subBold, align: .left, text: "review_rating")
        self.aboutLbl.config(color: TEXT_BLACK_COLOR!, font: subBold, align: .left, text: "about")
        self.desLbl.config(color: TEXT_BLACK_COLOR!, font: subReg, align: .left, text: "")
        self.nameLbl.config(color: TEXT_BLACK_COLOR!, font: subReg, align: .left, text: "")
        self.phoneBtn.config(color: TEXT_LITE_COLOR!, font: smallReg, align: .left, title: "")
        self.ratingCountLbl.config(color: TEXT_LITE_COLOR!, font: smallReg, align: .left, text: "")
        self.completedJobsLbl.config(color: TEXT_LITE_COLOR!, font: smallReg, align: .left, text: "")
        reviewTableView.register(UINib(nibName: "ReviewCell", bundle: nil), forCellReuseIdentifier: "ReviewCell")
        self.reviewTableView.contentInset = UIEdgeInsets.init(top: 0, left: 0, bottom: 100, right: 0 )
        self.viewAllBtn.config(color:PRIMARY_COLOR!, font: smallReg, align: .right, title: "view_all")
        self.userImgView.radius(value: 5.0)
        self.userImgView.backgroundColor = LINE_COLOR
        self.hireBtn.backgroundColor = PRIMARY_COLOR
        self.hireBtn.config(color: TEXT_WHITE_COLOR!, font: subBold, align: .center, title: "hire")
        self.reviewView.isHidden = true
        self.addAvailabilityButton()
        self.getProfile()
    }

    /// Clients see a button to open the lawyer's calendar (not shown in the hire flow,
    /// which already has its own bottom button, nor to lawyers).
    private func addAvailabilityButton() {
        guard LocalDefault().isUser() == true, viewType != "hire" else { return }
        availabilityBtn.backgroundColor = PRIMARY_COLOR
        availabilityBtn.setTitleColor(.white, for: .normal)
        availabilityBtn.titleLabel?.font = subBold
        availabilityBtn.setTitle(Utility.shared.localized("view_availability", fallback: "Ver disponibilidad y agendar"), for: .normal)
        availabilityBtn.setImage(UIImage(systemName: "calendar"), for: .normal)
        availabilityBtn.tintColor = .white
        availabilityBtn.imageEdgeInsets = UIEdgeInsets(top: 0, left: -8, bottom: 0, right: 0)
        availabilityBtn.layer.cornerRadius = 10
        availabilityBtn.isHidden = true
        availabilityBtn.addTarget(self, action: #selector(availabilityBtnTapped), for: .touchUpInside)
        availabilityBtn.translatesAutoresizingMaskIntoConstraints = false
        self.view.addSubview(availabilityBtn)
        NSLayoutConstraint.activate([
            availabilityBtn.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            availabilityBtn.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
            availabilityBtn.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -12),
            availabilityBtn.heightAnchor.constraint(equalToConstant: 50),
        ])
        // "Consultar" (written question) sits above "Ver disponibilidad y agendar", same style but outlined.
        consultBtn.backgroundColor = BACKGROUND_COLOR
        consultBtn.setTitleColor(PRIMARY_COLOR, for: .normal)
        consultBtn.titleLabel?.font = subBold
        consultBtn.setTitle(Utility.shared.localized("consult_lawyer", fallback: "Consultar"), for: .normal)
        consultBtn.setImage(UIImage(systemName: "bubble.left.and.bubble.right"), for: .normal)
        consultBtn.tintColor = PRIMARY_COLOR
        consultBtn.imageEdgeInsets = UIEdgeInsets(top: 0, left: -8, bottom: 0, right: 0)
        consultBtn.layer.cornerRadius = 10
        consultBtn.layer.borderWidth = 1.5
        consultBtn.layer.borderColor = PRIMARY_COLOR?.cgColor
        consultBtn.isHidden = true
        consultBtn.addTarget(self, action: #selector(consultBtnTapped), for: .touchUpInside)
        consultBtn.translatesAutoresizingMaskIntoConstraints = false
        self.view.addSubview(consultBtn)
        NSLayoutConstraint.activate([
            consultBtn.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            consultBtn.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
            consultBtn.bottomAnchor.constraint(equalTo: availabilityBtn.topAnchor, constant: -10),
            consultBtn.heightAnchor.constraint(equalToConstant: 50),
        ])
        self.scrollView.contentInset.bottom = 140
    }

    @objc private func consultBtnTapped() {
        let page = ConsultationsListPage()
        page.taskerId = self.tasker_id
        page.lawyerName = self.userDict.value(forKey: "name") as? String ?? ""
        page.hidesBottomBarWhenPushed = true
        self.navigationController?.pushViewController(page, animated: true)
    }

    @objc private func availabilityBtnTapped() {
        let page = LawyerAvailabilityPage()
        page.tasker_id = self.tasker_id
        page.lawyerName = self.userDict.value(forKey: "name") as? String
        page.hidesBottomBarWhenPushed = true
        self.navigationController?.pushViewController(page, animated: true)
    }
    //set values
    func setDetails()  {
        let ratingTxt = "★ \(self.userDict.value(forKey: "rating") as! String) (\(self.userDict.value(forKey: "reviews") as! String) \(Utility.shared.Json().value(forKey: "reviews") as! String))"
        
        let actTxt = "★ \(self.userDict.value(forKey: "rating") as! String)"
        let attributedStr = NSMutableAttributedString(string: ratingTxt)
        let termsRange = (ratingTxt as NSString).range(of: actTxt)
        attributedStr.addAttribute(NSAttributedString.Key.foregroundColor, value: RATING_GREEN!, range: termsRange)
        self.ratingCountLbl.attributedText = attributedStr
        let userimgURL = URL.init(string: self.userDict.value(forKey: "user_image") as! String)
        self.userImgView.sd_setImage(with: userimgURL, placeholderImage: #imageLiteral(resourceName: "placeholder_img"))
        self.nameLbl.text = self.userDict.value(forKey: "name") as? String
        self.phoneBtn.setTitle(self.userDict.value(forKey: "mobile") as? String, for: .normal)
        self.completedJobsLbl.text = "\(self.userDict.value(forKey: "completed_jobs") as! String) \(Utility.shared.Json().value(forKey: "jobs") ?? "")"
        if viewType == "hire"{
            self.hireBtn.isHidden = false
        }
        self.desLbl.text = self.userDict.value(forKey: "about") as? String
        self.desLbl.numberOfLines = 0
        self.desLbl.sizeToFit()
        
        self.bottomView.frame.origin.y = self.desLbl.frame.origin.y + self.desLbl.frame.size.height + 15
        self.taskImages.removeAllObjects()
        self.taskImages.addObjects(from: self.userDict.value(forKey: "portfolio") as! [Any])
        if taskImages.count == 0{
            self.imgScrollView.isHidden = true
            self.taskImgLbl.isHidden = true
        }else{
            self.imgScrollView.isHidden = false
            self.taskImgLbl.isHidden = false
        }
        
        self.reviewsArray.removeAllObjects()
        self.reviewsArray.addObjects(from: self.userDict.value(forKey: "recent_reviews") as! [Any])
        if reviewsArray.count == 0{
            self.reviewView.isHidden = true
        }else{
            if taskImages.count == 0{
                self.reviewView.frame.origin.y = 0
            }
            self.reviewView.isHidden = false
        }
        
        var leftPadding = 20
        let item_width = (FULL_WIDTH/3)+20
        var index = 0
        for dict in self.taskImages{
            let imageDict = dict as! NSDictionary
            let imgView = UIImageView()
            imgView.frame = CGRect.init(x: leftPadding, y: 0, width: Int(item_width), height: 110)
            let taskimgURL = URL.init(string: imageDict.value(forKey: "item_url") as! String)
            imgView.contentMode = .scaleAspectFill
            imgView.clipsToBounds = true
            imgView.radius(value: 5.0)
            imgView.sd_setImage(with: taskimgURL, placeholderImage: #imageLiteral(resourceName: "service_placeholder"))
            self.imgScrollView.addSubview(imgView)
            let imageBtn = UIButton()
            imageBtn.frame = CGRect.init(x: leftPadding, y: 0, width: Int(item_width), height: 110)
            imageBtn.tag = index
            imageBtn.addTarget(self, action: #selector(self.imageBtnTapped(_:)), for: .touchUpInside)
            if Utility.shared.isRTL(){
                imgView.transform = CGAffineTransform(scaleX: -1, y: 1)
            }
            self.imgScrollView.addSubview(imageBtn)
            leftPadding += Int(item_width+20)
            index += 1
            self.imgScrollView.contentSize = CGSize.init(width:leftPadding , height: 100)
        }
        self.reviewTableView.reloadData()
        self.checkRTL()
    }
    
    @IBAction func phoneBtnTapped(_ sender: Any) {
        let phoneNo = self.phoneBtn.titleLabel?.text
        if let url = URL(string: "tel://\(phoneNo!)"), UIApplication.shared.canOpenURL(url) {
            if #available(iOS 10, *) {
                UIApplication.shared.open(url)
            } else {
                UIApplication.shared.openURL(url)
            }
        }
    }
    //image btn tapped
    @objc func imageBtnTapped(_ sender: UIButton){
        let dict = self.taskImages.object(at: sender.tag) as! NSDictionary
        let imgView = ImageViewer()
        imgView.modalPresentationStyle = .fullScreen
        imgView.viewType = "portfolio"
        imgView.selectedDict = dict
        imgView.selectedIndex = sender.tag
        imgView.imageListArray = self.taskImages
        self.navigationController?.present(imgView, animated: true, completion: nil)
    }
    //get profile details
    func getProfile()  {
        self.scrollView.isHidden = true
        self.startLoading()
        let Obj = BaseAPI()
        Obj.getDetails(subURl: "\(VIEW_TASKER_API)/\(self.tasker_id)", onSuccess: {response in
            self.userDict = response.value as! NSDictionary
            let status_code = self.userDict.value(forKey: "status_code") as! Int
            if status_code == 200{
                self.setDetails()
                self.scrollView.isHidden = false
                self.availabilityBtn.isHidden = false
                self.consultBtn.isHidden = false
                
            }
            self.stopLoading()
        })
    }
    @IBAction func backBtnTapped(_ sender: Any) {
        self.navigationController?.popViewController(animated: true)
    }
    
    @IBAction func viewAllBtnTapped(_ sender: Any) {
        let reviewObj = ReviewsList()
        reviewObj.viewType = "tasker"
        reviewObj.reviwer_id = self.tasker_id
        self.navigationController?.pushViewController(reviewObj, animated: true)
    }
    @IBAction func hireBtnTapped(_ sender: Any) {
        
        let alertObj = AlertPage()
        alertObj.modalPresentationStyle = .overCurrentContext
        alertObj.viewType = "hire_confirm"
        alertObj.deleteRequest = {
            if !self.isHire{
                self.isHire = true
                self.hireTasker!()
            }
            
        }
        self.present(alertObj, animated: false, completion: nil)
    }
    
    //MARK: tableview delegate
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return self.reviewsArray.count
    }
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "ReviewCell", for: indexPath) as! ReviewCell
        let reviewDict =  self.reviewsArray.object(at: indexPath.row) as! NSDictionary
        cell.nameLbl.text = reviewDict.value(forKey: "name") as? String
        let dateStr = reviewDict.value(forKey: "date") as? String
        cell.userImgView.sd_setImage(with: URL.init(string:reviewDict.value(forKey: "user_image") as! String), placeholderImage: #imageLiteral(resourceName: "placeholder_img"))
        cell.timeLbl.text = Utility.shared.toLocal(dateStr: dateStr!, format: "dd.MMM.yyyy")
        cell.ratingLbl.text = reviewDict.value(forKey: "rating") as? String
        cell.locationLbl.text = reviewDict.value(forKey: "location") as? String
        cell.ratingDesLbl.text = reviewDict.value(forKey: "description") as? String
        
        return cell
    }
    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        return UITableView.automaticDimension
    }
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        
    }
    func tableView(_ tableView: UITableView, willDisplay cell: UITableViewCell, forRowAt indexPath: IndexPath) {
        self.viewDidLayoutSubviews()
    }
}
