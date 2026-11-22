//
//  PortfolioCell.swift
//  LexOne
//
//  Created by Roby on 05/10/20.
//  Copyright © 2020 Hitasoft. All rights reserved.
//

import UIKit

class PortfolioCell: UICollectionViewCell {
    @IBOutlet var portfolioImgView: UIImageView!
    @IBOutlet var deleteBtn: UIButton!
    override func awakeFromNib() {
        super.awakeFromNib()
        // Initialization code
        self.portfolioImgView.radius(value: 5.0)
        if Utility.shared.isRTL(){
                self.portfolioImgView.transform = CGAffineTransform(scaleX: -1, y: 1)
            }
    }

}
