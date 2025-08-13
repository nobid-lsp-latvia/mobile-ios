// SPDX-License-Identifier: EUPL-1.2

//
//  SceneDelegate.swift
//  edim
//
//  Created by Matīss Mamedovs on 01/11/2024.
//

import UIKit
import NetworkWrapperPackage
import AuthWrapperPackage
import DeviceInformationPackage
import UtilitiesPackage

class SceneDelegate: UIResponder, UIWindowSceneDelegate {
    
    var window: UIWindow?
    
    
    func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options connectionOptions: UIScene.ConnectionOptions) {
        
        AppApiProvider.shared.provider.delegate = self
        WalletInstance.shared.setUp()
        
        //ApiProvider.shared.provider.delegate = self
        // Use this method to optionally configure and attach the UIWindow `window` to the provided UIWindowScene `scene`.
        // If using a storyboard, the `window` property will automatically be initialized and attached to the scene.
        // This delegate does not imply the connecting scene or session are new (see `application:configurationForConnectingSceneSession` instead).
        guard let windowScene = (scene as? UIWindowScene) else { return }
        
        let rootViewController: UIViewController
        
        if DeviceInfoManager.shared.canEnterApp() {
            let hasMainPid: Bool = UserDefaultsManager.shared.get(key: OnboardingDestination.MAIN_PID_ISSUED) ?? false
            if hasMainPid {
                rootViewController = FastLoginViewController()
            } else {
                rootViewController = ContentViewController(params: "")
            }
        } else {
            rootViewController = RootedDeviceViewController()
        }
        
        
        let navigationController = UINavigationController(rootViewController: rootViewController)
        
        let window = UIWindow(windowScene: windowScene)
        window.rootViewController = navigationController
        self.window = window
        window.makeKeyAndVisible()
    }
    
    func sceneDidDisconnect(_ scene: UIScene) {
        // Called as the scene is being released by the system.
        // This occurs shortly after the scene enters the background, or when its session is discarded.
        // Release any resources associated with this scene that can be re-created the next time the scene connects.
        // The scene may re-connect later, as its session was not necessarily discarded (see `application:didDiscardSceneSessions` instead).
    }
    
    func sceneDidBecomeActive(_ scene: UIScene) {
        // Called when the scene has moved from an inactive state to an active state.
        // Use this method to restart any tasks that were paused (or not yet started) when the scene was inactive.
    }
    
    func sceneWillResignActive(_ scene: UIScene) {
        // Called when the scene will move from an active state to an inactive state.
        // This may occur due to temporary interruptions (ex. an incoming phone call).
    }
    
    func sceneWillEnterForeground(_ scene: UIScene) {
        // Called as the scene transitions from the background to the foreground.
        // Use this method to undo the changes made on entering the background.
    }
    
    func sceneDidEnterBackground(_ scene: UIScene) {
        // Called as the scene transitions from the foreground to the background.
        // Use this method to save data, release shared resources, and store enough scene-specific state information
        // to restore the scene back to its current state.
    }
    
    func scene(_ scene: UIScene, openURLContexts URLContexts: Set<UIOpenURLContext>) {
        if let url = URLContexts.first?.url, url.scheme == "openid-credential-offer" {
            print(url.absoluteString)
            Task {
                let model = await WalletInstance.shared.qrcodeIssue(uri: url.absoluteString)
                print(url.scheme)
            }

        } else {
            if SessionData.shared.hasDeeplinkFilePath() {
                SessionData.shared.setDeeplinkFilePath()
                SessionData.shared.cleanDeeplinkUserDefaults()
                
                NotificationCenter.default.post(name: Notification.Name(SessionData.DEEPLINK_NOTIFICATION_NAME), object: nil)
            }
        }
        
    }
}

extension SceneDelegate: CommonServiceManagerProtocol {
    nonisolated func requestCompleted() {
        
    }
    
    nonisolated func requestFailed() {
        
    }
    
    nonisolated func unauthorizedError() {
        
    }
    
    nonisolated func criticalError() {
        
    }
    
    nonisolated func unrecognizedError(code: String) {
        
    }
    
    nonisolated func versionUpdateError(code: String) {
        
    }
}
