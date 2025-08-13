// SPDX-License-Identifier: EUPL-1.2

//
//  AppApiProvider.swift
//  edim
//
//  Created by Matīss Mamedovs on 21/11/2024.
//
import Foundation
import NetworkWrapperPackage
import Moya

public class AppApiProvider: ApiProvider {
    
    @MainActor public static let shared = AppApiProvider()
    
    public override init() { super.init() }
    
    public let provider = RefreshbleMoyaProvider<ApiService>(plugins: [NetworkLoggerPlugin(configuration: NetworkLoggerPlugin.Configuration(logOptions: .verbose))])
    
    fileprivate func getTargetName() -> String {
        guard let target = Bundle.main.object(forInfoDictionaryKey: "CFBundleExecutable") as? String else {
            return ""
        }
        
        return target
    }
    
    
    fileprivate func getInfoFile() -> NSDictionary? {
        let targetName: String = getTargetName()
        var resource: String = ""
        switch targetName {
        case "edim":
            resource = "Backend-Edim"
        case "edim-test":
            resource = "Backend-Test"
        default:
            resource = ""
        }
        if let path = Bundle.main.path(forResource: resource, ofType: "plist") {
            guard let dictionary = NSDictionary(contentsOfFile: path) else {
                return nil
            }
            
            return dictionary
        }
        
        return nil
    }
    
    @MainActor public func getPersonBackendBase() -> String {
        if let dict = getInfoFile() {
            if let url = dict["PersonBaseURL"] as? String {
                return url
            }
        }
        
        return ""
    }
    
    @MainActor public func getWalletBackendBase() -> String {
        if let dict = getInfoFile() {
            if let url = dict["WalletBaseURL"] as? String {
                return url
            }
        }
        
        return ""
    }
    
    @MainActor public func getSessionBackendBase() -> String {
        if let dict = getInfoFile() {
            if let url = dict["SessionBaseURL"] as? String {
                return url
            }
        }
        
        return ""
    }
    
    @MainActor public func getEparakstsAuth() -> String {
        if let dict = getInfoFile() {
            if let url = dict["EparakstsAuth"] as? String {
                return url
            }
        }
        
        return ""
    }
    
    @MainActor public func getEparakstsWalletBackendBase() -> String {
        if let dict = getInfoFile() {
            if let url = dict["EparakstsWalletBaseUrl"] as? String {
                return url
            }
        }
        
        return ""
    }

}
