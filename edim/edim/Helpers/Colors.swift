// SPDX-License-Identifier: EUPL-1.2

//
//  Colors.swift
//  edim
//
//  Created by Matīss Mamedovs on 31/01/2025.
//

import Foundation
import UIKit
import DeviceInformationPackage

@MainActor
public struct Colors: Sendable {
    static var BACKGROUND_COLOR: UIColor {
        switch DeviceInfoManager.shared.getStringTheme {
        case "dark":
            return UIColor(hexString: "#292826")
        case "light":
            return UIColor(hexString: "#EEEAE3")
        default:
            return UIColor(hexString: "#EEEAE3")
        }
    }
    
    static var LABEL_COLOR: UIColor {
        switch DeviceInfoManager.shared.getStringTheme {
        case "dark":
            return UIColor(hexString: "#e3dfd6")
        case "light":
            return UIColor(hexString: "#3C402B")
        default:
            return UIColor(hexString: "#3C402B")
        }
    }
    
    static var PASSCODE_PIN_BORDER_COLOR: UIColor {
        switch DeviceInfoManager.shared.getStringTheme {
        case "dark":
            return UIColor(hexString: "#e3dfd6")
        case "light":
            return UIColor(hexString: "#C1BFB5")
        default:
            return UIColor(hexString: "#C1BFB5")
        }
    }
    
    static var PIN_FILL_BLACK_COLOR: UIColor {
        switch DeviceInfoManager.shared.getStringTheme {
        case "dark":
            return UIColor(hexString: "#e3dfd6")
        case "light":
            return UIColor(hexString: "#3C402B")
        default:
            return UIColor(hexString: "#3C402B")
        }
    }
    
    static var PIN_KEY_BUTTON_COLOR: UIColor {
        switch DeviceInfoManager.shared.getStringTheme {
        case "dark":
            return UIColor(hexString: "#3c3936")
        case "light":
            return UIColor(hexString: "#FBFBFB")
        default:
            return UIColor(hexString: "#3C402B")
        }
    }
    
    static var FAST_LOGIN_CONTENT_COLOR: UIColor {
        switch DeviceInfoManager.shared.getStringTheme {
        case "dark":
            return UIColor(hexString: "#e3dfd6")
        case "light":
            return UIColor(hexString: "#0042BA")
        default:
            return UIColor(hexString: "#3C402B")
        }
    }
    
    static var FAST_LOGIN_BUTTON_TEXT_COLOR: UIColor {
        switch DeviceInfoManager.shared.getStringTheme {
        case "dark":
            return UIColor(hexString: "#292826")
        case "light":
            return UIColor(hexString: "#FFFFFF")
        default:
            return UIColor(hexString: "#3C402B")
        }
    }
}


extension UIColor {
    convenience init(hexString: String) {
        let hex = hexString.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int = UInt64()
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3: // RGB (12-bit)
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6: // RGB (24-bit)
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8: // ARGB (32-bit)
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 0, 0, 0)
        }
        self.init(red: CGFloat(r) / 255, green: CGFloat(g) / 255, blue: CGFloat(b) / 255, alpha: CGFloat(a) / 255)
    }
}
