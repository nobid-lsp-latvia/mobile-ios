// SPDX-License-Identifier: EUPL-1.2

//
//  AppDelegate.swift
//  edim
//
//  Created by Matīss Mamedovs on 01/11/2024.
//

import UIKit
import UtilitiesPackage

@main
class AppDelegate: UIResponder, UIApplicationDelegate {
    
    var FIRST_LOAD: String = "FIRST_LOAD"
    
    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        // Override point for customization after application launch.
        AppDelegateHelper.shared.setUpNavigationBar()
        if SessionData.shared.hasDeeplinkFilePath() {
            SessionData.shared.setDeeplinkFilePath()
            SessionData.shared.cleanDeeplinkUserDefaults()
        }
                
        let set: String? = UserDefaultsManager.shared.get(key: FIRST_LOAD) ?? nil
        if set == nil {
            UserDefaultsManager.shared.set(value: Language.en.rawValue, key: AppDestination.LANGUAGE_CODE)
            UserDefaultsManager.shared.set(value: "set", key: FIRST_LOAD)
        }
        
        BaseInjector.shared.flowInjector = AppFlowConfigurator.shared
        return true
    }
    
    // MARK: UISceneSession Lifecycle
    
    func application(_ application: UIApplication, configurationForConnecting connectingSceneSession: UISceneSession, options: UIScene.ConnectionOptions) -> UISceneConfiguration {
        // Called when a new scene session is being created.
        // Use this method to select a configuration to create the new scene with.
        return UISceneConfiguration(name: "Default Configuration", sessionRole: connectingSceneSession.role)
    }
    
    func application(_ application: UIApplication, didDiscardSceneSessions sceneSessions: Set<UISceneSession>) {
        // Called when the user discards a scene session.
        // If any sessions were discarded while the application was not running, this will be called shortly after application:didFinishLaunchingWithOptions.
        // Use this method to release any resources that were specific to the discarded scenes, as they will not return.
    }
}

