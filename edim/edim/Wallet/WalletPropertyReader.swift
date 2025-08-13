// SPDX-License-Identifier: EUPL-1.2

//
//  WalletPropertyReader.swift
//  edim
//
//  Created by Matīss Mamedovs on 11/11/2024.
//

import Foundation

final class WalletPropertyReader: Sendable {
    static let shared = WalletPropertyReader()
    
    fileprivate func getTargetName() -> String {
        guard let target = Bundle.main.object(forInfoDictionaryKey: "CFBundleExecutable") as? String else {
            return ""
        }
        
        return target
    }
        
    func getIssuerUrl() -> String {
        return getPlist()?["IssuerURL"] as? String ?? ""
    }
    
    func getClientID() -> String {
        return getPlist()?["ClientID"] as? String ?? ""
    }
    
    func getRedirectURI() -> String {
        return getPlist()?["RedirectURI"] as? String ?? ""
    }
    
    func getAuthRequired() -> Bool {
        return getPlist()?["AuthRequired"] as? Bool ?? false
    }

}

extension WalletPropertyReader {
    func getPlist() -> [String: Any]? {
        var config: [String: Any]?
        
        let targetName: String = getTargetName()
        var resource: String = ""
        switch targetName {
        case "edim":
            resource = "WalletInfo-Edim"
        case "edim-test":
            resource = "WalletInfo-Test"
        default:
            resource = ""
        }
        
        if let infoPlistPath = Bundle.main.url(forResource: resource, withExtension: "plist") {
            do {
                let infoPlistData = try Data(contentsOf: infoPlistPath)
                
                if let dict = try PropertyListSerialization.propertyList(from: infoPlistData, options: [], format: nil) as? [String: Any] {
                    config = dict
                }
            } catch {
                print(error)
            }
        }
        
        return config
    }
}
