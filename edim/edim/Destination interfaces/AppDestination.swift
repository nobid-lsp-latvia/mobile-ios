// SPDX-License-Identifier: EUPL-1.2

//
//  AppDestination.swift
//  edim
//
//  Created by Matīss Mamedovs on 04/02/2025.
//

import DeviceInformationPackage
import UtilitiesPackage

final class AppDestination: Destination, Sendable {
    public static let LANGUAGE_CODE: String = "LANGUAGE_CODE"
        
    public static let shared = AppDestination()
    
    public override init() {
        super.init()
    }
    
    override func start() {
        Task {
            guard let localInit = await self.local else {
                return
            }
            
            switch localInit.funcName {
            case .getState:
                await self.getState(localInit: localInit)
            default:
                break
            }
        }
        
    }
}

extension AppDestination {
    fileprivate func getState(localInit: LocalInitObject) async {
        let doc = WalletInstance.shared.fetchMainPidDocument()
        let nameBearer = doc?.getBearersName()
        let name = (nameBearer?.first ?? "") + " " + (nameBearer?.last ?? "")
        let theme: String = DeviceInfoManager.shared.getStringTheme
        var respObj: [String: String] = [:]
        respObj["language"] = UserDefaultsManager.shared.get(key: AppDestination.LANGUAGE_CODE) ?? "lv"
        respObj["fullName"] = name
        respObj["theme"] = theme
        respObj["system"] = "ios"
        
        if let local = self.local {
            Task {
                await self.inject(id: local.id, status: .SUCCESS, message: nil, data: respObj)
            }
        }
    }
}
