//
//  SubCatCell.swift
//  LexOne
//
//  Created by Roby on 29/09/20.
//  Copyright © 2020 Hitasoft. All rights reserved.
//

import UIKit

class SubCatCell: UITableViewCell {

    @IBOutlet var subCatImgView: UIImageView!
    @IBOutlet var nameLbl: UILabel!
    
    override func awakeFromNib() {
        super.awakeFromNib()
        // Initialization code
        self.nameLbl.config(color: TEXT_BLACK_COLOR!, font: smallReg, align: .left, text: "")
        self.subCatImgView.backgroundColor = LINE_COLOR
        self.subCatImgView.radius(value: 5.0)
        
        if Utility.shared.isRTL(){
             self.nameLbl.transform = CGAffineTransform(scaleX: -1, y: 1)
             self.subCatImgView.transform = CGAffineTransform(scaleX: -1, y: 1)
            self.nameLbl.textAlignment = .right
         }

    }

    override func setSelected(_ selected: Bool, animated: Bool) {
        super.setSelected(selected, animated: animated)

        // Configure the view for the selected state
    }
    
}
