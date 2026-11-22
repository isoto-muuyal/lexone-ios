# Uncomment the next line to define a global platform for your project
platform :ios, '16.0'

project 'LexOne.xcodeproj'

target 'LexAyuda' do
  # Comment the next line if you don't want to use dynamic frameworks
  use_frameworks!

  # Pods for LexAyuda

  pod 'Alamofire'
  pod 'IQKeyboardManagerSwift'
  pod 'SwiftyJSON'
  pod 'FBSDKLoginKit'
  pod 'GoogleSignIn'
  pod 'UITextView+Placeholder'
  pod 'MGStarRatingView'
  pod 'MaterialComponents/Cards'
  pod 'MXSegmentedPager'
  pod 'AwaitToast'
  pod 'TCProgressBar'
  pod 'SDWebImage'
  pod 'Firebase/Analytics'
  pod 'FirebaseUI/Auth'
  pod 'FirebaseUI/Phone'
  pod 'Firebase/Messaging'
  pod 'Stripe'
  pod 'Socket.IO-Client-Swift',' ~> 15.2.0'
  pod 'GoogleMaps'
  pod 'GooglePlaces'
  pod 'Firebase/Crashlytics'
  
  # AddOns
  pod 'GoogleMLKit/SmartReply'
  pod 'Giphy'
  pod 'SwiftyGif'
  pod 'Google-Mobile-Ads-SDK'
  pod 'iRecordView'

post_install do |installer|
  installer.pods_project.targets.each do |target|
    target.build_configurations.each do |config|
      config.build_settings["IPHONEOS_DEPLOYMENT_TARGET"] = "16.0"
    end
  end
end

end
