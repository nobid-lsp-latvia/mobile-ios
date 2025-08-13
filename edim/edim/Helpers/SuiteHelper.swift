// SPDX-License-Identifier: EUPL-1.2

//
//  SuiteHelper.swift
//  edim
//
//  Created by Matīss Mamedovs on 03/04/2025.
//

import Foundation

final public class SuiteHelper: Sendable {
    public static let shared = SuiteHelper()
    
    public func getSuiteName() -> String {
        let bundleID = Bundle.main.bundleIdentifier
        NSLog("NOBID-EUDIW suite is \(String(describing: bundleID))")
        switch bundleID {
        case "lv.zzdats.edim":
            return "group.lv.zzdats.edim.share1"
        case "lv.lvrtc.edim.test":
            return "group.lv.lvrtc.edim.test.share"
        default:
            return ""
        }
    }
}
